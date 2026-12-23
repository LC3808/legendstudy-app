import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../internal_grades/grade_pages.dart' show internalCapabilitiesProvider;
import '../feedback/essay_feedback.dart';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../credits/credit_balance.dart';
import '../../shared/widgets/shell_widgets.dart';
import '../../shared/widgets/legendstudy_lab_entry.dart';

/// LegendStudy LAB home. LAB is the umbrella: 논술 LAB / 내신 LAB / 수능 LAB.
/// 논술 LAB remains the primary CTA; 수능 LAB reuses the native scoring/results
/// screen. 내신 LAB retains its coming-soon state.
class LabPage extends ConsumerWidget {
  const LabPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ShellPage(
    children: [
      const AppHeader(title: 'LAB'),
      const CreditBalanceCard(showTopUp: true, compact: true),
      // Owner order (2026-12-07): 논술 → 수능 → 내신.
      const LegendStudyLabEntry(),
      const EssayFeedback(bugOnly: true),
      const SizedBox(height: 12),
      const _LabServiceCard(
        icon: Icons.assessment_outlined,
        title: '수능 LAB',
        subtitle: '모의고사·수능 채점부터 점수 입력, 오답 복습까지.',
        note: '모의고사·수능 준비를 위한 나만의 학습 저장소',
        available: true,
        route: '/lab/csat-mock',
      ),
      const SizedBox(height: 12),
      _LabServiceCard(
        icon: Icons.school_outlined,
        title: '내신 LAB',
        subtitle: '관심 대학을 기준으로 내신 성적의 강점과 보완점을 분석해요.',
        note: '내신 준비를 위한 나만의 학습 저장소',
        available:
            ref.watch(internalCapabilitiesProvider).value?['grades'] == true,
        route: '/lab/school-record',
      ),
      const SizedBox(height: 12),
      const _LabServiceCard(
        icon: Icons.account_balance_outlined,
        title: '입시 LAB',
        subtitle: '대학과 학과를 찾고, 공식 모집 정보와 입결을 확인해요.',
        note: '관심 대학부터 목표, 실제 지원과 입시 일정까지',
        available: true,
        route: '/lab/admissions',
      ),
    ],
  );
}

/// A LAB service row with an explicit availability badge. "준비 중" rows stay
/// tappable so the user can read what the service will do.
class _LabServiceCard extends StatelessWidget {
  const _LabServiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.note,
    required this.available,
    required this.route,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final String note;
  final bool available;
  final String route;

  @override
  Widget build(BuildContext context) => LabEntryCard(
    icon: icon,
    accent: available ? AppTokens.primary : const Color(0xFF0F766E),
    title: title,
    description: subtitle,
    note: note,
    route: route,
    status: available ? null : const LabStatusBadge(available: false),
  );
}

/// 이용 가능 / 준비 중 badge — never color-only (the text label carries the state).
class LabStatusBadge extends StatelessWidget {
  const LabStatusBadge({super.key, required this.available});
  final bool available;
  @override
  Widget build(BuildContext context) {
    final label = available ? '이용 가능' : '준비 중';
    final bg = available ? AppTokens.primarySoft : AppTokens.background;
    final fg = available ? AppTokens.primaryInk : AppTokens.textSecondary;
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppTokens.radiusPill),
          border: Border.all(color: AppTokens.cardBorder),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }
}
