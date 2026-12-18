import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/notifications/domain/notification_models.dart';
import 'package:legendstudy_app/features/notifications/presentation/notifications_page.dart';

UserNotification meal(String? id) => UserNotification.fromJson({
  'id': 'synthetic-notice',
  'type': 'meal_comment',
  'target_type': 'meal_post',
  'target_id': id,
  'title': '댓글',
  'body': '새 댓글',
  'created_at': '2026-12-12T01:00:00Z',
});
void main() {
  test('meal target routes only when rollout flag enabled', () {
    const id = '00000000-0000-4000-8000-000000000001';
    expect(
      meal(id).route,
      const bool.fromEnvironment('MEAL_COMMUNITY_ENABLED')
          ? '/meals/community/$id'
          : null,
    );
  });
  test('arbitrary URLs and malformed IDs cannot become routes', () {
    for (final id in [
      null,
      'https://bad.invalid',
      '../../admin',
      'a?x=1',
      '',
    ]) {
      expect(meal(id).route, isNull);
    }
  });
  test('existing target routes and unknown fail-closed preserved', () {
    expect(NotificationTarget.inquiry.route, '/my/feedback');
    expect(NotificationTarget.badge.route, '/badges');
    expect(NotificationTarget.unknown.route, isNull);
  });
  test('all meal notification kinds use concise category', () {
    for (final kind in ['meal_comment', 'meal_like', 'meal_school']) {
      expect(notificationCategory(kind), '급식 자랑');
    }
  });
}
