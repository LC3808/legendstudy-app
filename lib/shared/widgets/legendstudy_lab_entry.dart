import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import 'shell_widgets.dart';

/// Uses the same native card interaction as the other LAB entries.
class LegendStudyLabEntry extends StatelessWidget {
  const LegendStudyLabEntry({super.key});

  @override
  Widget build(BuildContext context) => LsCard(
    child: ListTile(
      minTileHeight: 104,
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.edit_note_outlined),
      title: Text('논술 LAB', style: AppTokens.cardTitle),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text('논술 LAB은 웹페이지에서 보면 더 편해요.', style: AppTokens.secondary),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push('/lab/essay'),
    ),
  );
}
