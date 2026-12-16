// 수능 LAB — 점수 직접 입력 저장 시임(Codex 연동점)
//
// Claude(UI)는 입력 화면이 호출할 인터페이스만 정의한다. 실제 저장/등급 산출은
// Codex 가 Supabase 백엔드 구현으로 provider 를 override 하여 연동한다.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'manual_score_models.dart';

abstract interface class ManualScoreController {
  /// 응시한 과목의 원점수·(선택)등급을 일괄 저장한다.
  Future<ManualScoreSaveResult> submit(ManualScoreSubmission submission);
}

/// UI 전용 기본 구현. 백엔드 미연동 상태를 명시적으로 돌려준다.
/// TODO(Codex): Supabase 저장 + 등급컷 산출 + input_method='self_reported'
/// 태깅 + 학생/시스템 등급 내부 구분을 구현한 컨트롤러로 이 provider 를 override.
class UnwiredManualScoreController implements ManualScoreController {
  const UnwiredManualScoreController();
  @override
  Future<ManualScoreSaveResult> submit(
    ManualScoreSubmission submission,
  ) async => const ManualScoreSaveResult.notWired();
}

final manualScoreControllerProvider = Provider<ManualScoreController>(
  (ref) => const UnwiredManualScoreController(),
);
