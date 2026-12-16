// A. 내신 LAB 홈. 학기별 입력 coverage와 주요 행동(성적 입력/분석/학교 기출/대학 분석)을
// 보여준다. 숫자 요약은 홈에서 계산하지 않고, 분석 화면의 grade_analysis로 넘긴다.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/shell_widgets.dart';
import '../application/providers.dart';
import '../domain/models.dart';
import '../internal_lab.dart';
import 'widgets.dart';

class InternalLabHomePage extends ConsumerWidget {
  const InternalLabHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transcripts = ref.watch(transcriptsProvider);
    return ShellPage(
      children: [
        if (kInternalLabPreview) const PreviewExampleBanner(),
        const AppHeader(
          title: '내신 LAB',
          subtitle: '학기별 내신 성적을 입력하고, 전체·교과별 평균과 변화 추이를 확인해요.',
        ),
        SectionHeader('내 성적', topPadding: 0),
        transcripts.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppTokens.space16),
            child: LinearProgressIndicator(),
          ),
          error: (e, _) => InternalLabUnavailable(error: e),
          data: (items) => _CoverageCard(items: items),
        ),
        const SectionHeader('성적 관리'),
        _ActionTile(
          icon: Icons.edit_note_outlined,
          title: '성적 입력',
          subtitle: '학년·학기를 고르고 과목별 등급을 입력해요.',
          onTap: () => context.push('/lab/school-record/grades/edit'),
        ),
        const SizedBox(height: AppTokens.space12),
        _ActionTile(
          icon: Icons.fact_check_outlined,
          title: '학기별 성적 관리',
          subtitle: '입력한 학기를 확인하고 수정·삭제해요.',
          onTap: () => context.push('/lab/school-record/grades'),
        ),
        const SizedBox(height: AppTokens.space12),
        _ActionTile(
          icon: Icons.insights_outlined,
          title: '성적 분석',
          subtitle: '전체·교과별 평균과 학기별 변화 추이를 확인해요.',
          onTap: () => context.push('/lab/school-record/analysis'),
        ),
        const SectionHeader('학교별 기출 · 시험지'),
        _ActionTile(
          icon: Icons.menu_book_outlined,
          title: '학교별 기출문제',
          subtitle: '우리 학교 시험지를 찾아 보고 응용 문제도 만들어요.',
          onTap: () => context.push('/lab/school-record/exams'),
        ),
        const SizedBox(height: AppTokens.space12),
        _ActionTile(
          icon: Icons.add_a_photo_outlined,
          title: '시험지 등록',
          subtitle: '우리 학교 시험지를 올리고 포인트를 받아요.',
          onTap: () => context.push('/lab/school-record/exams/upload'),
        ),
        const SizedBox(height: AppTokens.space12),
        _ActionTile(
          icon: Icons.folder_shared_outlined,
          title: '나의 자료 · 응용 문제',
          subtitle: '제공한 자료와 만든 응용 문제를 확인해요.',
          onTap: () => context.push('/lab/school-record/exams/mine'),
        ),
        const SectionHeader('더 보기'),
        _ActionTile(
          icon: Icons.school_outlined,
          title: '대학 입시 분석',
          subtitle: '관심 대학 기준 공식 환산을 확인해요. (화면 준비 중)',
          onTap: () => context.push('/lab/school-record/admissions'),
        ),
      ],
    );
  }
}

class _CoverageCard extends StatelessWidget {
  const _CoverageCard({required this.items});
  final List<Transcript> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return LsCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('아직 입력한 내신 성적이 없어요.', style: AppTokens.cardTitle),
            const SizedBox(height: AppTokens.space8),
            Text(
              '학년·학기를 고르고 과목별 등급을 입력하면 전체·교과별 평균을 볼 수 있어요.',
              style: AppTokens.secondary,
            ),
          ],
        ),
      );
    }
    return LsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(),
            _SemesterRow(transcript: items[i]),
          ],
        ],
      ),
    );
  }
}

class _SemesterRow extends StatelessWidget {
  const _SemesterRow({required this.transcript});
  final Transcript transcript;
  @override
  Widget build(BuildContext context) {
    final c = transcript.context;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.termLabel, style: AppTokens.cardTitle),
                const SizedBox(height: 2),
                Text(
                  '${c.schoolNameSnapshot} · ${transcript.courses.length}과목 · ${transcript.coverage.label}',
                  style: AppTokens.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => LsCard(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      child: Row(
        children: [
          Icon(icon, size: AppTokens.iconSize),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTokens.cardTitle),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTokens.secondary),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    ),
  );
}
