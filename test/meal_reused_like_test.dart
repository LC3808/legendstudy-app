// Ported from Muselry 54e20f0 test/user_activity_likes_test.dart, controller group.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/meal_community/like_controller.dart';
import 'package:legendstudy_app/features/meal_community/like_state.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';

const userId = 'synthetic-user';
void main() {
  group('optimistic like controller', () {
    test(
      'rapid taps and refresh cannot overlap a write; server count wins',
      () async {
        var current = const LikeState(likeCount: 4);
        final pending = Completer<void>();
        var writes = 0;
        var changes = 0;
        var activeOperations = 0;
        final controller = LikeController(
          userId: userId,
          load: () async => current,
          write: (liked) async {
            writes++;
            await pending.future;
          },
          onChanged: () => changes++,
          onOperationStart: () => activeOperations++,
          onOperationEnd: () => activeOperations--,
        );
        addTearDown(controller.dispose);
        await controller.refresh();
        final first = controller.toggle();
        expect(controller.state.liked, true);
        expect(controller.state.likeCount, 5);
        expect(controller.state.inFlight, true);
        await controller.toggle();
        await controller.refresh();
        expect(writes, 1);
        expect(activeOperations, 1);
        current = const LikeState(liked: true, likeCount: 7);
        pending.complete();
        await first;
        expect(controller.state.likeCount, 7);
        expect(controller.state.inFlight, false);
        expect(changes, 1);
        expect(activeOperations, 0);
      },
    );

    test('failed write rolls back and releases lock for retry', () async {
      var fail = true;
      var current = const LikeState(liked: true, likeCount: 3);
      final controller = LikeController(
        userId: userId,
        load: () async => current,
        write: (_) async {
          if (fail) throw Exception('offline');
          current = const LikeState(likeCount: 2);
        },
        onChanged: () {},
      );
      addTearDown(controller.dispose);
      await controller.refresh();
      await expectLater(controller.toggle(), throwsException);
      expect(controller.state.liked, true);
      expect(controller.state.likeCount, 3);
      expect(controller.state.inFlight, false);
      fail = false;
      await controller.toggle();
      expect(controller.state.liked, false);
      expect(controller.state.likeCount, 2);
    });

    test(
      'successful write followed by failed GET never rolls back commit',
      () async {
        var committed = false;
        var changed = false;
        final controller = LikeController(
          userId: userId,
          load: () async {
            if (committed) throw Exception('offline GET');
            return const LikeState(likeCount: 2);
          },
          write: (_) async {
            committed = true;
          },
          onChanged: () {
            changed = true;
          },
        );
        addTearDown(controller.dispose);
        await controller.refresh();
        await controller.toggle();
        expect(changed, true);
        expect(controller.state.liked, true);
        expect(controller.state.likeCount, 3);
        expect(controller.state.inFlight, false);
        expect(controller.state.error, isNotNull);
      },
    );

    test(
      'logout/dispose ignores completion and does not invalidate new session',
      () async {
        final pending = Completer<void>();
        var changes = 0;
        final controller = LikeController(
          userId: userId,
          load: () async => const LikeState(),
          write: (_) => pending.future,
          onChanged: () => changes++,
        );
        await controller.refresh();
        final operation = controller.toggle();
        controller.dispose();
        pending.complete();
        await operation;
        expect(changes, 0);
      },
    );

    test(
      'anonymous toggle requires auth; unavailable targets cannot be liked',
      () async {
        var writes = 0;
        final anonymous = LikeController(
          userId: null,
          load: () async => const LikeState(),
          write: (_) async {
            writes++;
          },
          onChanged: () {},
        );
        addTearDown(anonymous.dispose);
        await expectLater(
          anonymous.toggle(),
          throwsA(isA<SignedOutException>()),
        );
        final removed = LikeController(
          userId: userId,
          load: () async => const LikeState(available: false),
          write: (_) async {
            writes++;
          },
          onChanged: () {},
        );
        addTearDown(removed.dispose);
        await removed.refresh();
        await removed.toggle();
        expect(writes, 0);
      },
    );

    test('unlike cannot display a negative count', () async {
      final pending = Completer<void>();
      final controller = LikeController(
        userId: userId,
        load: () async => const LikeState(liked: true),
        write: (_) => pending.future,
        onChanged: () {},
      );
      addTearDown(controller.dispose);
      await controller.refresh();
      final operation = controller.toggle();
      expect(controller.state.likeCount, 0);
      pending.complete();
      await operation;
    });
  });
}
