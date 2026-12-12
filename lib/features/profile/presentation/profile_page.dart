import '../../meal_community/meal_repository.dart';
import '../../badges/badge_pages.dart';
import '../../applications/applications_page.dart';
import '../../credits/credit_balance.dart';
import '../../lab/score_summary.dart';
import '../avatar.dart';
import '../../../core/theme/app_theme.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'learning_info_row.dart';
import 'profile_completion_card.dart';
import 'aspirations_card.dart';
import '../../study/study_providers.dart';
import '../../personal/personal_providers.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../shared/widgets/shell_widgets.dart';

const _myCardPadding = EdgeInsets.symmetric(
  horizontal: AppTokens.space16,
  vertical: AppTokens.space8,
);

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final profile = ref.watch(currentProfileProvider);
    final currentUserId = auth.value?.userId;
    return ShellPage(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(child: AppHeader(title: 'MY')),
            IconButton(
              tooltip: '공지사항',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => context.push('/notices'),
              icon: const Icon(Icons.campaign_outlined),
            ),
            IconButton(
              tooltip: '설정',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => context.push('/my/settings'),
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ),
        LsCard(
          padding: _myCardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              auth.when(
                loading: () =>
                    const LinearProgressIndicator(semanticsLabel: '계정 상태 확인'),
                error: (_, _) => ErrorState(
                  message: '계정 상태를 확인하지 못했어요.',
                  onRetry: () => ref.invalidate(authStateProvider),
                ),
                data: (state) => state.isAuthenticated
                    ? profile.when(
                        loading: () => const LinearProgressIndicator(
                          semanticsLabel: '프로필 불러오는 중',
                        ),
                        error: (_, _) => ErrorState(
                          message: '프로필을 불러오지 못했어요.',
                          onRetry: () => ref.invalidate(currentProfileProvider),
                        ),
                        data: (p) => Row(
                          children: [
                            SizedBox(
                              width: 56,
                              child: ProfileAvatar(
                                key: ValueKey(currentUserId),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p?.displayName ?? '닉네임 설정',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  if (p?.displayName?.trim().isNotEmpty != true)
                                    TextButton(
                                      onPressed: () => context.push('/my/edit'),
                                      child: const Text('프로필 설정'),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    : GuestAccountPrompt(onLogin: () => context.push('/auth')),
              ),
              if (auth.value?.isAuthenticated == true) ...[
                const Divider(height: 24),
                const LearningInfoRow(),
              ],
            ],
          ),
        ),
        if (!auth.isLoading &&
            !auth.hasError &&
            auth.value?.isAuthenticated == true) ...[
          const SizedBox(height: 12),
          const LsCard(
            padding: _myCardPadding,
            child: CreditBalanceCard(showTopUp: true, showHistory: true),
          ),
          const ProfileCompletionCard(),
          const SectionHeader('학습'),
          Consumer(
            builder: (context, ref, _) {
              final study = ref.watch(studyControllerProvider);
              return LsCard(
                level: LsSurfaceLevel.group,
                padding: _myCardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(study.summary),
                    const SizedBox(height: 8),
                    LsListRow(
                      title: '공부 추이 보기',
                      icon: Icons.bar_chart,
                      onTap: () => context.push('/my/trends'),
                    ),
                    const Divider(),
                    LsListRow(
                      title: '공부하러 가기',
                      icon: Icons.timer_outlined,
                      onTap: () {
                        study.selectMock(false);
                        context.go('/study');
                      },
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          const MyBadgeEntry(),
          const SectionHeader('LAB'),
          const LsCard(
            level: LsSurfaceLevel.group,
            padding: _myCardPadding,
            child: MyScoreSummary(),
          ),
          const SectionHeader('관심 대학·학과'),
          const AspirationsCard(),
          const SizedBox(height: 12),
          const ApplicationsEntry(),
          if (mealCommunityEnabled)
            LsListRow(
              title: '내 급식 자랑',
              icon: Icons.photo_camera_outlined,
              onTap: () => context.push('/my/meal-posts'),
            ),
          const SectionHeader('나의 자료'),
          LsCard(
            level: LsSurfaceLevel.group,
            padding: _myCardPadding,
            child: Column(
              children: [
                LsListRow(
                  title: '저장한 자료',
                  icon: Icons.bookmark_border,
                  onTap: () => context.push('/my/saved'),
                ),
                const Divider(),
                LsListRow(
                  title: '최근 본 자료',
                  icon: Icons.history,
                  onTap: () => context.push('/my/recent'),
                ),
                const Divider(),
                LsListRow(
                  title: '다운로드한 자료',
                  icon: Icons.download_outlined,
                  onTap: () => context.push('/my/downloads'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
