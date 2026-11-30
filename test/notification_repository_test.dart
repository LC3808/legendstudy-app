import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:legendstudy_app/features/notifications/data/notification_repository.dart';

void main() {
  SupabaseNotificationRepository repository(Object? data, {int status = 200}) {
    final client = SupabaseClient(
      'https://example.invalid',
      'fixture-publishable-key',
      httpClient: MockClient((request) async {
        expect(request.url.path, '/rest/v1/rpc/user_notifications_list');
        expect(jsonDecode(request.body), {
          'p_limit': 50,
          'p_offset': 0,
          'p_unread_only': false,
        });
        return http.Response(
          jsonEncode(data),
          status,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);
    return SupabaseNotificationRepository(client);
  }

  test('APP88/89 four RPC response types and parameters stay compatible', () async {
    final calls = <String>[];
    final client = SupabaseClient(
      'https://example.invalid',
      'fixture-key',
      httpClient: MockClient((request) async {
        final name = request.url.path.split('/').last;
        calls.add(name);
        Object response;
        switch (name) {
          case 'user_notifications_list':
            expect(jsonDecode(request.body), {
              'p_limit': 50,
              'p_offset': 0,
              'p_unread_only': false,
            });
            response = {
              'dto_version': 'notification-v1',
              'limit': 50,
              'offset': 0,
              'unread': 2,
              'items': <Object>[],
            };
          case 'user_notifications_unread_count':
            response = 2;
          case 'user_notification_mark_read':
            expect(jsonDecode(request.body), {'p_id': 'fixture-id'});
            response = true;
          case 'user_notifications_mark_all_read':
            response = 2;
          default:
            throw StateError(name);
        }
        return http.Response(
          jsonEncode(response),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(client.dispose);
    final api = SupabaseNotificationRepository(client);
    expect((await api.list()).items, isEmpty);
    expect(await api.unreadCount(), 2);
    expect(await api.markRead('fixture-id'), isTrue);
    await api
        .markAllRead(); // Existing void consumer accepts the SQL integer count.
    expect(calls.length, 4);
  });

  test(
    'existing RPC contract accepts successful empty and nonempty results',
    () async {
      expect(
        (await repository({
          'dto_version': 'notification-v1',
          'items': <Object?>[],
        }).list()).items,
        isEmpty,
      );
      final result = await repository({
        'dto_version': 'notification-v1',
        'items': [
          {'id': 'one', 'title': '새 소식', 'is_read': false},
        ],
        'unread': 1,
      }).list();
      expect(result.items.single.title, '새 소식');
      expect(result.unread, 1);
    },
  );
  for (final malformed in [
    null,
    <Object?>[],
    <String, dynamic>{},
    {'items': <Object?>[]},
    {'dto_version': 'notification-v1'},
    {'dto_version': 'notification-v1', 'items': 'invalid'},
    {
      'dto_version': 'notification-v1',
      'items': ['invalid'],
    },
    {
      'dto_version': 'notification-v1',
      'items': [
        {'id': ''},
      ],
    },
  ]) {
    test('malformed response is not an empty inbox: $malformed', () async {
      await expectLater(
        repository(malformed).list(),
        throwsA(isA<FormatException>()),
      );
    });
  }
  test('missing production RPC preserves the API error', () async {
    await expectLater(
      repository({
        'message': 'missing',
        'code': 'PGRST202',
      }, status: 404).list(),
      throwsA(
        isA<PostgrestException>().having((e) => e.code, 'code', 'PGRST202'),
      ),
    );
  });
}
