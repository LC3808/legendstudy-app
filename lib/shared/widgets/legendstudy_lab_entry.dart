import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import 'shell_widgets.dart';

/// A compact, content-sized service entry with its purpose visible before entry.
class LabEntryCard extends StatelessWidget {
  const LabEntryCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.note,
    required this.route,
    this.status,
    this.accent = const Color(0xFF4338CA),
  });
  final IconData icon;
  final String title;
  final String description;
  final String? note;
  final String route;
  final Widget? status;
  final Color accent;

  @override
  Widget build(BuildContext context) => LsCard(
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      minVerticalPadding: 0,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            ),
            child: Icon(icon, size: 22, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: AppTokens.cardTitle)),
          if (status != null) ...[status!, const SizedBox(width: 8)],
          const Icon(Icons.chevron_right, size: 20),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(description, style: Theme.of(context).textTheme.bodyMedium),
            if (note != null) ...[
              const SizedBox(height: 6),
              Text(note!, style: AppTokens.secondary.copyWith(fontSize: 13)),
            ],
          ],
        ),
      ),
      onTap: () => context.push(route),
    ),
  );
}

class LegendStudyLabEntry extends StatelessWidget {
  const LegendStudyLabEntry({super.key});

  @override
  Widget build(BuildContext context) => const LabEntryCard(
    icon: Icons.edit_note_outlined,
    title: '논술 LAB',
    description: '대학별 평가 기준에 맞춰, 내 답안을 점검하고 다시 고쳐 써 보세요.',
    note: '긴 답안을 작성하거나 결과를 자세히 살펴볼 때는 웹에서 더 편리하게 이용할 수 있어요.',
    route: '/lab/essay',
  );
}
