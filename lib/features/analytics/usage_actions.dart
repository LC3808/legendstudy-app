import 'analytics_guard.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'analytics_providers.dart';
import 'domain/analytics_service.dart';
import 'domain/analytics_events.dart';

final usageActionsProvider = Provider<UsageActions>(
  (ref) => UsageActions(ref.watch(analyticsServiceProvider)),
);

/// Behaviour only. No user identity, search text, answers or URLs are sent.
class UsageActions {
  const UsageActions(this.analytics);
  final AnalyticsService analytics;
  static void record(BuildContext context, String event) {
    try {
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(usageActionsProvider).feature(event);
    } catch (_) {
      // Standalone viewers can run without an app provider scope.
    }
  }

  static const features = {
    AnalyticsEvents.essayLabView,
    AnalyticsEvents.mealExpand,
    AnalyticsEvents.mealBoardView,
    AnalyticsEvents.mealPostCreate,
    AnalyticsEvents.mealCommentCreate,
    AnalyticsEvents.mealLike,
    AnalyticsEvents.calendarExpand,
    AnalyticsEvents.schoolSchedulePin,
    AnalyticsEvents.calendarMore,
    AnalyticsEvents.mockExamSelect,
    AnalyticsEvents.wrongNoteView,
    AnalyticsEvents.m9AnalysisDetail,
    AnalyticsEvents.m9Resume,
    AnalyticsEvents.wrongNoteDetail,
    AnalyticsEvents.wrongNotePaperView,
    AnalyticsEvents.mockScoresView,
    AnalyticsEvents.resultCutoffView,
    AnalyticsEvents.materialSearch,
    AnalyticsEvents.pdfView,
    AnalyticsEvents.bookmarkAdd,
    AnalyticsEvents.bookmarkRemove,
    AnalyticsEvents.studyTimerStart,
    AnalyticsEvents.studyTimerComplete,
    AnalyticsEvents.internalLabView,
    AnalyticsEvents.gradeBatchSave,
    AnalyticsEvents.transcriptOcrResult,
    AnalyticsEvents.admissionSearch,
    AnalyticsEvents.admissionGoalSave,
    AnalyticsEvents.admissionScore,
    AnalyticsEvents.admissionCompare,
    AnalyticsEvents.admissionMinimum,
    AnalyticsEvents.admissionSimulate,
    AnalyticsEvents.admissionEffect,
    AnalyticsEvents.admissionGradeLab,
    AnalyticsEvents.admissionExamLab,
    AnalyticsEvents.admissionRefresh,
    AnalyticsEvents.admissionHome,
    AnalyticsEvents.admissionPractice,
    AnalyticsEvents.admissionHistoryView,
    AnalyticsEvents.scenarioResult,
    AnalyticsEvents.schoolExamOpen,
    AnalyticsEvents.schoolAiResult,
  };
  void feature(String event, {int? durationMs}) {
    if (!features.contains(event)) return;
    _send(event, {
      AnalyticsParamKeys.schemaVersion: 2,
      if (durationMs != null && durationMs >= 0)
        AnalyticsParamKeys.durationMs: durationMs,
    });
  }

  static void recordLab(
    BuildContext context,
    String event, {
    String? localKey,
  }) {
    if (!features.contains(event)) return;
    try {
      final a = ProviderScope.containerOf(
        context,
        listen: false,
      ).read(usageActionsProvider);
      if (localKey == null) {
        a.feature(event);
      } else {
        a.analytics.logEventOnce(localKey, event, {
          AnalyticsParamKeys.schemaVersion: 2,
        });
      }
    } catch (_) {
      /* Independent of feature success. */
    }
  }

  void menuClick(int index) {
    const menus = ['home', 'materials', 'study', 'lab', 'my'];
    if (index < 0 || index >= menus.length) return;
    _send(AnalyticsEvents.menuClick, {
      AnalyticsParamKeys.menuId: menus[index],
      AnalyticsParamKeys.schemaVersion: 2,
    });
  }

  void _send(String event, Map<String, Object?> params) {
    try {
      analytics.logEvent(event, params);
    } catch (_) {
      /* Analytics cannot interrupt a user action. */
    }
  }
}
