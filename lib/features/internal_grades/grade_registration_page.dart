import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'lab_presentation.dart';

class GradeRegistrationPage extends StatelessWidget {
  const GradeRegistrationPage({super.key});
  Widget action(
    BuildContext context,
    IconData icon,
    String title,
    String caption,
    String value, {
    bool primary = false,
  }) => LabSurface(
    color: primary ? AppTokens.primarySoft : null,
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.pop(context, value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTokens.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: AppTokens.primary, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: LabText.card),
                  const SizedBox(height: 8),
                  Text(caption, style: AppTokens.secondary),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, size: 20),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => LabPageTheme(
    child: Scaffold(
      appBar: AppBar(title: const Text('성적 등록')),
      body: ListView(
        padding: const EdgeInsets.all(LabSpace.page),
        children: [
          const SizedBox(height: 24),
          Text('성적을 어떻게\n등록할까요?', style: LabText.title),
          const SizedBox(height: 32),
          action(
            context,
            Icons.camera_alt_outlined,
            '성적표 촬영',
            '사진으로 간편하게 입력해요.',
            'camera',
            primary: true,
          ),
          const SizedBox(height: 16),
          action(
            context,
            Icons.photo_library_outlined,
            '사진 불러오기',
            '갤러리에서 성적표를 선택해요.',
            'gallery',
          ),
          const SizedBox(height: 16),
          action(
            context,
            Icons.picture_as_pdf_outlined,
            'PDF 불러오기',
            '여러 페이지도 한 번에 확인해요.',
            'pdf',
          ),
          const SizedBox(height: 16),
          action(
            context,
            Icons.edit_outlined,
            '직접 입력',
            '과목과 등급을 입력해요.',
            'manual',
          ),
        ],
      ),
    ),
  );
}
