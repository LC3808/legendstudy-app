import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../notices/notices.dart';
import '../data/notification_repository.dart';
import '../domain/notification_models.dart';
import 'notification_providers.dart';

/// Screen-session memory only. Never persist notice copies or another user's
/// read receipts. A source failure keeps its last successful snapshot visible.
class CenterSource<T> {
  const CenterSource({
    this.items = const [],
    this.loading = false,
    this.loaded = false,
    this.error,
    this.hasMore = false,
    this.nextOffset = 0,
    this.lastSuccess,
    this.unread = 0,
  });
  final List<T> items;
  final bool loading, loaded, hasMore;
  final Object? error;
  final int nextOffset, unread;
  final DateTime? lastSuccess;
  bool get cached => loaded && error != null;
  CenterSource<T> busy() => CenterSource(
    items: items,
    loading: true,
    loaded: loaded,
    hasMore: hasMore,
    nextOffset: nextOffset,
    lastSuccess: lastSuccess,
    unread: unread,
  );
  CenterSource<T> failed(Object e) => CenterSource(
    items: items,
    loaded: loaded,
    error: e,
    hasMore: hasMore,
    nextOffset: nextOffset,
    lastSuccess: lastSuccess,
    unread: unread,
  );
}

class NotificationCenterState {
  const NotificationCenterState({
    this.notices = const CenterSource<Notice>(),
    this.personal = const CenterSource<UserNotification>(),
    this.owner,
    this.authPending = false,
    this.signedOut = false,
    this.readBusy = false,
    this.readError = false,
  });
  final CenterSource<Notice> notices;
  final CenterSource<UserNotification> personal;
  final String? owner;
  final bool authPending, signedOut, readBusy, readError;
  NotificationCenterState copy({
    CenterSource<Notice>? notices,
    CenterSource<UserNotification>? personal,
    bool? readBusy,
    bool? readError,
  }) => NotificationCenterState(
    notices: notices ?? this.notices,
    personal: personal ?? this.personal,
    owner: owner,
    authPending: authPending,
    signedOut: signedOut,
    readBusy: readBusy ?? this.readBusy,
    readError: readError ?? this.readError,
  );
}

final notificationCenterProvider =
    NotifierProvider.autoDispose<
      NotificationCenterController,
      NotificationCenterState
    >(NotificationCenterController.new);

class NotificationCenterController extends Notifier<NotificationCenterState> {
  int _epoch = 0;
  bool _noticeBusy = false, _personalBusy = false;
  final Set<String> _reading = {};
  final Set<String> _confirmedRead = {};

  @override
  NotificationCenterState build() {
    final epoch = ++_epoch;
    _noticeBusy = false;
    _personalBusy = false;
    _reading.clear();
    _confirmedRead.clear();
    ref.watch(noticeApiProvider);
    ref.watch(notificationRepositoryProvider);
    final auth = ref.watch(
      authStateProvider.selectAsync((s) => (s.userId, s.failure)),
    );
    var authTimedOut = false;
    unawaited(
      auth.then((_) {
        if (authTimedOut && _valid(epoch)) ref.invalidateSelf();
      }, onError: (Object error, StackTrace stack) {}),
    );
    unawaited(
      Future<void>.microtask(() async {
        if (_valid(epoch)) await loadNotices();
      }),
    );
    // Watching identity rather than every token refresh prevents duplicate loads.
    unawaited(
      Future<void>.microtask(() async {
        String? owner;
        Object? authError;
        try {
          final result = await auth.timeout(notificationRequestTimeout);
          owner = result.$1;
          authError = result.$2;
        } catch (e) {
          authTimedOut = e is TimeoutException;
          authError = e;
        }
        if (!_valid(epoch)) return;
        state = NotificationCenterState(
          owner: owner,
          signedOut: owner == null && authError == null,
          notices: state.notices,
          personal: authError != null
              ? CenterSource<UserNotification>(error: authError)
              : owner == null
              ? const CenterSource<UserNotification>()
              : const CenterSource<UserNotification>(loading: true),
        );
        // Independent completion: neither failure suppresses the other lane.
        if (owner != null && authError == null) unawaited(loadPersonal());
      }),
    );
    return const NotificationCenterState(
      authPending: true,
      notices: CenterSource<Notice>(loading: true),
      personal: CenterSource<UserNotification>(loading: true),
    );
  }

  bool _valid(int epoch) => ref.mounted && epoch == _epoch;
  bool _owned(int epoch, String? owner) =>
      _valid(epoch) &&
      state.owner == owner &&
      ref.read(authStateProvider).asData?.value.userId == owner;

  Future<void> loadNotices({bool more = false}) async {
    if (_noticeBusy) return;
    if (more && !state.notices.hasMore) return;
    _noticeBusy = true;
    final epoch = _epoch;
    final prior = state.notices;
    final offset = more ? prior.nextOffset : 0;
    state = state.copy(notices: prior.busy());
    try {
      final api = ref.read(noticeApiProvider);
      if (api == null) throw const BackendUnavailable('Notices unavailable');
      final feed = await api.list(offset).timeout(notificationRequestTimeout);
      if (!_valid(epoch)) return;
      final byId = <String, Notice>{
        if (more)
          for (final n in prior.items) n.id: n,
        for (final n in feed.items) n.id: n,
      };
      final next = offset + feed.items.length;
      state = state.copy(
        notices: CenterSource(
          items: byId.values.toList(),
          loaded: true,
          hasMore: feed.items.isNotEmpty && next < feed.total,
          nextOffset: next,
          unread: feed.unread,
          lastSuccess: DateTime.now(),
        ),
      );
    } catch (e) {
      if (_valid(epoch)) state = state.copy(notices: prior.failed(e));
    } finally {
      if (_valid(epoch)) _noticeBusy = false;
    }
  }

  Future<void> loadPersonal({bool more = false}) async {
    if (_personalBusy || state.authPending) return;
    if (state.owner == null) {
      if (!state.signedOut) ref.invalidateSelf();
      return;
    }
    if (more && !state.personal.hasMore) return;
    _personalBusy = true;
    final epoch = _epoch;
    final owner = state.owner;
    final prior = state.personal;
    final offset = more ? prior.nextOffset : 0;
    state = state.copy(personal: prior.busy());
    try {
      final api = ref.read(notificationRepositoryProvider);
      if (api == null) {
        throw const BackendUnavailable('Notifications unavailable');
      }
      final feed = await api
          .list(limit: 50, offset: offset)
          .timeout(notificationRequestTimeout);
      if (!_owned(epoch, owner)) return;
      final byId = <String, UserNotification>{
        if (more)
          for (final n in prior.items) n.id: n,
        for (final n in feed.items)
          n.id: _confirmedRead.contains(n.id) ? n.copyWith(isRead: true) : n,
      };
      state = state.copy(
        personal: CenterSource(
          items: byId.values.toList(),
          loaded: true,
          hasMore: feed.items.length == 50,
          nextOffset: offset + feed.items.length,
          unread: feed.unread,
          lastSuccess: DateTime.now(),
        ),
      );
    } catch (e) {
      if (_owned(epoch, owner)) {
        state = state.copy(personal: state.personal.failed(e));
      }
    } finally {
      if (_valid(epoch)) _personalBusy = false;
    }
  }

  Future<void> refresh({bool notices = true, bool personal = true}) async {
    if (state.authPending) return;
    await Future.wait([
      if (notices) loadNotices(),
      if (personal) loadPersonal(),
    ]);
  }

  Future<bool> markPersonalRead(String id) async {
    final epoch = _epoch, owner = state.owner;
    if (owner == null || _reading.contains(id)) return false;
    final item = state.personal.items.where((n) => n.id == id).firstOrNull;
    if (item == null) return false;
    if (item.isRead) return true;
    _reading.add(id);
    try {
      final api = ref.read(notificationRepositoryProvider);
      if (api == null) return false;
      final ok = await api.markRead(id).timeout(notificationRequestTimeout);
      if (!_owned(epoch, owner)) return false;
      if (!ok) {
        state = state.copy(readError: true);
        return false;
      }
      _confirmedRead.add(id);
      final p = state.personal;
      state = state.copy(
        readError: false,
        personal: CenterSource(
          items: [
            for (final n in p.items) n.id == id ? n.copyWith(isRead: true) : n,
          ],
          loaded: p.loaded,
          loading: p.loading,
          error: p.error,
          hasMore: p.hasMore,
          nextOffset: p.nextOffset,
          lastSuccess: p.lastSuccess,
          unread: (p.unread - 1).clamp(0, p.unread),
        ),
      );
      ref.invalidate(unreadNotificationCountProvider);
      return true;
    } catch (_) {
      if (_owned(epoch, owner)) state = state.copy(readError: true);
      return false;
    } finally {
      if (_valid(epoch)) _reading.remove(id);
    }
  }

  /// Existing RPC scope is all personal rows, not service notices or a filter.
  Future<void> markAllPersonalRead() async {
    if (state.owner == null || state.readBusy || _personalBusy) return;
    final epoch = _epoch, owner = state.owner;
    state = state.copy(readBusy: true, readError: false);
    try {
      final api = ref.read(notificationRepositoryProvider);
      if (api == null) {
        throw const BackendUnavailable('Notifications unavailable');
      }
      await api.markAllRead().timeout(notificationRequestTimeout);
      if (!_owned(epoch, owner)) return;
      // Reload server state: notifications created during the RPC remain unread.
      await loadPersonal();
      if (_owned(epoch, owner)) ref.invalidate(unreadNotificationCountProvider);
    } catch (_) {
      if (_owned(epoch, owner)) state = state.copy(readError: true);
    } finally {
      if (_owned(epoch, owner)) state = state.copy(readBusy: false);
    }
  }
}
