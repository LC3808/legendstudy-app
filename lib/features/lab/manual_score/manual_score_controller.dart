import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_providers.dart';
import 'manual_score_models.dart';

abstract interface class ManualScoreController {
  Future<List<ManualRecord>> list();
  Future<void> submit(ManualScoreSubmission submission);
  Future<void> remove(ManualRecord record);
}

final manualScoreControllerProvider = Provider<ManualScoreController>((ref) {
  final owner = ref.watch(authStateProvider).asData?.value.userId;
  final client = ref.watch(supabaseClientProvider);
  return RpcManualScores((name, params) async {
    if (owner == null ||
        client == null ||
        client.auth.currentUser?.id != owner) {
      throw StateError('login required');
    }
    final result = await client.rpc<dynamic>(
      name,
      params: {...params, 'p_owner': owner},
    );
    if (client.auth.currentUser?.id != owner) {
      throw StateError('account changed');
    }
    return result;
  });
});

final manualRecordsProvider = FutureProvider.autoDispose<List<ManualRecord>>(
  (ref) => ref.watch(manualScoreControllerProvider).list(),
  retry: (_, _) => null,
);

class RpcManualScores implements ManualScoreController {
  RpcManualScores(this.call);
  final Future<dynamic> Function(String, Map<String, dynamic>) call;
  @override
  Future<List<ManualRecord>> list() async {
    final rows = await call('list_own_manual_scores', {});
    return [
      for (final j in rows as List)
        ManualRecord.fromJson(j as Map<String, dynamic>),
    ];
  }

  @override
  Future<void> submit(ManualScoreSubmission submission) async {
    if (submission.isEmpty || submission.subjects.any((s) => !s.rawInRange)) {
      throw const FormatException();
    }
    await call('save_own_manual_scores', {'p_payload': submission.toJson()});
  }

  @override
  Future<void> remove(ManualRecord record) async {
    await call('delete_own_manual_score', {
      'p_id': record.id,
      'p_revision': record.revision,
    });
  }
}
