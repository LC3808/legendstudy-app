// Adapted from Muselry 54e20f0: lib/features/likes/like_controller.dart.
import 'like_state.dart';

import 'package:flutter/foundation.dart';

import '../../core/supabase/supabase_providers.dart';

/// One controller per rendered target and session; server results reconcile counts.
/// Only one operation at a time; disposed sessions cannot publish late results.
class LikeController extends ChangeNotifier {
  final String? userId;
  final Future<LikeState> Function() load;
  final Future<void> Function(bool liked) write;
  final void Function() onChanged;
  final void Function()? onOperationStart;
  final void Function()? onOperationEnd;

  LikeController({
    required this.userId,
    required this.load,
    required this.write,
    required this.onChanged,
    this.onOperationStart,
    this.onOperationEnd,
    LikeState initial = const LikeState(loading: true),
  }) : _state = initial;

  LikeState _state;
  bool mounted = true;
  LikeState get state => _state;
  set state(LikeState value) {
    _state = value;
    if (mounted) notifyListeners();
  }

  void sync(LikeState value) {
    if (!_busy && mounted) state = value;
  }

  @override
  void dispose() {
    mounted = false;
    super.dispose();
  }

  bool _busy = false;

  Future<void> refresh() async {
    if (_busy || !mounted) return;
    _busy = true;
    onOperationStart?.call();
    state = LikeState(
      liked: state.liked,
      likeCount: state.likeCount,
      available: state.available,
      loading: true,
    );
    try {
      final result = await load();
      if (mounted) state = result;
    } catch (_) {
      if (mounted) {
        state = LikeState(
          liked: state.liked,
          likeCount: state.likeCount,
          error: '좋아요를 불러오지 못했어요. 다시 시도해 주세요.',
        );
      }
    } finally {
      _busy = false;
      onOperationEnd?.call();
    }
  }

  Future<void> toggle() async {
    if (userId == null) throw const SignedOutException();
    if (_busy || !mounted || !state.available || state.error != null) return;
    final previous = state;
    final liked = !previous.liked;
    final optimistic = LikeState(
      liked: liked,
      likeCount: (previous.likeCount + (liked ? 1 : -1)).clamp(0, 1 << 31),
    );
    _busy = true;
    onOperationStart?.call();
    state = LikeState(
      liked: optimistic.liked,
      likeCount: optimistic.likeCount,
      inFlight: true,
    );
    try {
      try {
        await write(liked);
      } catch (_) {
        if (mounted) state = previous;
        rethrow;
      }
      if (!mounted) return;
      onChanged();
      // A committed write must not be rolled back because a subsequent GET fails.
      // A fresh read also reconciles idempotent duplicate inserts/deletes.
      try {
        final confirmed = await load();
        if (mounted) state = confirmed;
      } catch (_) {
        if (mounted) {
          state = LikeState(
            liked: optimistic.liked,
            likeCount: optimistic.likeCount,
            error: '좋아요를 저장했지만 최신 상태를 확인하지 못했어요.',
          );
        }
      }
    } finally {
      _busy = false;
      onOperationEnd?.call();
    }
  }
}
