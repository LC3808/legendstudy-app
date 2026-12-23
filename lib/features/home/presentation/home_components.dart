import '../customization/home_insight.dart';
import '../../../shared/widgets/legendstudy_lab_entry.dart';
import '../../learning/learning_widgets.dart';
import '../../badges/badge_pages.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../personal/personal_providers.dart';
import '../../../shared/widgets/shell_widgets.dart';
import '../../content/content_providers.dart';
import '../../study/study_providers.dart';
import '../../study/domain/study_models.dart';
import '../../content/presentation/content_results.dart';
import '../../notifications/presentation/notification_bell.dart';

/// Greeting with adjacent editing and notification actions.
class HomeGreeting extends ConsumerWidget {
  const HomeGreeting({super.key, this.notificationEntry, this.editEntry});
  final Widget? notificationEntry, editEntry;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final owner = auth.asData?.value.userId;
    final name = owner != null && profile?.id == owner
        ? profile?.displayName?.trim()
        : null;
    final label = Text(
      name?.isNotEmpty == true
          ? '$name님, 반가워요'
          : owner != null
          ? '오늘도 반가워요'
          : '오늘도 공부를 시작해 볼까요?',
      style: AppTokens.cardTitle,
    );
    final greeting = Semantics(header: true, child: label);
    final actions = Row(
      key: const ValueKey('home-header-actions'),
      mainAxisSize: MainAxisSize.min,
      children: [
        notificationEntry ?? const NotificationBell(),
        const BadgeHeaderIcon(),
        if (editEntry != null) editEntry!,
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final titleStyle = AppTokens.pageTitle.copyWith(
                color: AppTokens.textPrimary,
                letterSpacing: -.6,
              );
              final title = Text('LegendStudy+', style: titleStyle);
              final measurement = TextPainter(
                text: TextSpan(
                  text: 'LegendStudy+',
                  style: DefaultTextStyle.of(context).style.merge(titleStyle),
                ),
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
              )..layout();
              final fits =
                  measurement.width + 12 + 48 * 3 <= constraints.maxWidth;
              measurement.dispose();
              if (fits) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [title, actions],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title,
                  const SizedBox(height: 8),
                  Align(alignment: Alignment.centerRight, child: actions),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, box) {
              final measure = TextPainter(
                text: TextSpan(
                  text: label.data,
                  style: DefaultTextStyle.of(context).style.merge(label.style),
                ),
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
              )..layout();
              final fits = measure.width + 32 <= box.maxWidth;
              measure.dispose();
              if (owner == null || !fits) return greeting;
              return Row(
                children: [
                  greeting,
                  const Flexible(child: HomeBadgeSummary()),
                ],
              );
            },
          ),
          const SizedBox(height: 6),
          const Text(
            '기출부터 성적 관리까지, 오늘의 학습을 이어가세요.',
            style: AppTokens.secondary,
          ),
        ],
      ),
    );
  }
}

class HomeCsatCard extends StatelessWidget {
  const HomeCsatCard({super.key});
  @override
  Widget build(BuildContext context) => const LabEntryCard(
    icon: Icons.fact_check_outlined,
    accent: AppTokens.primary,
    title: '수능 LAB',
    description: '모의고사 채점부터 성적 분석, 오답 복습까지.',
    route: '/lab/csat-mock',
  );
}

class HomeStudyCard extends ConsumerWidget {
  const HomeStudyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final study = ref.watch(studyControllerProvider);
    final auth = ref.watch(authStateProvider);
    final owner = auth.asData?.value.userId;
    final showRank =
        owner != null && study.ready && study.signedInOwner == owner;
    final time = study.summaryComplete && !study.historyStale
        ? studyDuration(study.week.last)
        : null;
    return DailyUtilityCard(
      title: '나의 공부 시간',
      accentColor: AppTokens.info,
      icon: Icons.timer_outlined,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: HomeStudyMetric(
                    label: '오늘 공부',
                    value: time == null
                        ? Text(study.summary, style: AppTokens.secondary)
                        : Text(time),
                  ),
                ),
                if (showRank) ...[
                  const VerticalDivider(width: 28, thickness: 1),
                  const Expanded(child: ConfirmedStudySummary(home: true)),
                ],
              ],
            ),
          ),
          if (const bool.fromEnvironment('APP96_QA') &&
              time != null &&
              !auth.isLoading &&
              !auth.hasError &&
              study.authReady &&
              study.signedInOwner == owner)
            StudyMini(study.week, koreanDay(study.nowMs), study.studyGoal),
        ],
      ),
      action: TextButton(
        onPressed: () => context.go('/study'),
        child: const Text('학습으로 이동'),
      ),
    );
  }
}

class HomeSection extends StatelessWidget {
  const HomeSection({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [SectionHeader(title, topPadding: 0), child],
  );
}

class HomeRecentUpdates extends ConsumerStatefulWidget {
  const HomeRecentUpdates({super.key});

  @override
  ConsumerState<HomeRecentUpdates> createState() => _HomeRecentUpdatesState();
}

class _HomeRecentUpdatesState extends ConsumerState<HomeRecentUpdates> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeRecentContentProvider);
    final visibleState = state.whenData(
      (items) => items.take(expanded ? 6 : 2).toList(),
    );
    final count = state.asData?.value.length ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ContentResults(
          state: visibleState,
          onRetry: () => ref.invalidate(homeRecentContentProvider),
        ),
        if (count > 2)
          Semantics(
            button: true,
            label: expanded ? '최근 업데이트 접기' : '최근 업데이트 더보기',
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => setState(() => expanded = !expanded),
                icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
                label: Text(expanded ? '접기' : '더보기'),
              ),
            ),
          ),
      ],
    );
  }
}

class HomeSearch extends StatefulWidget {
  const HomeSearch({super.key});
  @override
  State<HomeSearch> createState() => HomeSearchState();
}

class HomeSearchState extends State<HomeSearch> {
  final input = TextEditingController();
  void submit() {
    FocusScope.of(context).unfocus();
    context.go(
      Uri(path: '/materials', queryParameters: {'q': input.text}).toString(),
    );
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: input,
    maxLength: 200,
    textInputAction: TextInputAction.search,
    onSubmitted: (_) => submit(),
    decoration: InputDecoration(
      hintText: '모의고사, 과목, 연도 검색',
      hintMaxLines: 2,
      counterText: '',
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space16,
        vertical: AppTokens.space12,
      ),
      suffixIcon: IconButton(
        tooltip: '자료 검색',
        onPressed: submit,
        icon: const Icon(Icons.search),
      ),
    ),
  );
}
