// 수능 LAB — 점수 직접 입력 공용 위젯
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'manual_score_models.dart';

/// 등급 한 줄 배지. 학생 입력 등급과 시스템 추정 등급을 동시에 보이지 않는다
/// (Owner 2026-12-16 item 5). (grade, source) 한 쌍만 렌더한다.
class ManualGradeBadge extends StatelessWidget {
  const ManualGradeBadge(this.view, {super.key});
  final ManualGradeView view;

  @override
  Widget build(BuildContext context) {
    if (!view.visible) {
      return Text('등급 정보 준비 중', style: AppTokens.caption);
    }
    final student = view.source == ManualGradeSource.student;
    final confirmed = view.source == ManualGradeSource.officialConfirmed;
    final bg = student || confirmed ? AppTokens.primarySoft : AppTokens.background;
    final fg = student || confirmed ? AppTokens.primaryInk : AppTokens.textSecondary;
    return Semantics(
      label: view.fullLabel,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                border: Border.all(color: AppTokens.cardBorder),
              ),
              child: Text(
                view.sourceTag,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
            const SizedBox(width: AppTokens.space8),
            Text(
              view.valueLabel,
              style: AppTokens.cardTitle.copyWith(color: AppTokens.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}

/// "서비스 준비 중이에요." 안내(Owner item 1). 준비 중 메뉴 탭 시 사용.
void showComingSoon(BuildContext context) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger
    ?..clearSnackBars()
    ..showSnackBar(
      const SnackBar(
        content: Text('서비스 준비 중이에요.'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
}
