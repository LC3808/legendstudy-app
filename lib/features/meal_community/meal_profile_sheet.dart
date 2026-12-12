import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase/supabase_providers.dart';
import '../personal/domain/personal_models.dart';
import '../personal/personal_providers.dart';
import '../profile/nickname_validation.dart';
import '../school/domain/school.dart';
import '../school/presentation/school_search_picker.dart';
import '../school/school_providers.dart';

Future<bool> showMealProfileSetup(
  BuildContext context,
  UserProfile? profile, {
  bool requireNickname = true,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) =>
          MealProfileSheet(profile: profile, requireNickname: requireNickname),
    ) ==
    true;

class MealProfileSheet extends ConsumerStatefulWidget {
  const MealProfileSheet({
    required this.profile,
    this.requireNickname = true,
    super.key,
  });
  final bool requireNickname;
  final UserProfile? profile;
  @override
  ConsumerState<MealProfileSheet> createState() => _MealProfileSheetState();
}

class _MealProfileSheetState extends ConsumerState<MealProfileSheet> {
  final name = TextEditingController();
  late final needsName =
      widget.requireNickname &&
      widget.profile?.displayName?.trim().isNotEmpty != true;
  late final needsSchool =
      widget.profile?.neisOfficeCode?.isNotEmpty != true ||
      widget.profile?.neisSchoolCode?.isNotEmpty != true;
  School? school;
  bool busy = false, pending = false, touched = false;
  String? error;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy) return;
    setState(() => touched = true);
    if (needsName && nicknameValidationError(name.text) != null) return;
    if (needsSchool && (school == null || pending)) return;
    final owner = ref.read(authStateProvider).value?.userId;
    if (owner == null) return;
    bool sameOwner() =>
        mounted && ref.read(authStateProvider).value?.userId == owner;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repository = ref.read(profileRepositoryProvider);
      // Re-read before writing so another profile editor is never overwritten.
      final latest = await repository.fetchCurrentProfile();
      if (!sameOwner()) return;
      if (needsName && latest?.displayName?.trim().isNotEmpty != true) {
        await repository.upsertCurrentProfile(displayName: name.text.trim());
      }
      if (!sameOwner()) return;
      if (needsSchool &&
          (latest?.neisOfficeCode?.isNotEmpty != true ||
              latest?.neisSchoolCode?.isNotEmpty != true)) {
        await repository.updateSchoolSelection(
          officeCode: school!.officeCode,
          schoolCode: school!.schoolCode,
        );
      }
      if (!sameOwner() || !mounted) return;
      ref.invalidate(currentProfileProvider);
      ref.invalidate(schoolSelectionProvider);
      Navigator.pop(context, true);
    } catch (_) {
      if (sameOwner()) setState(() => error = '저장하지 못했어요. 잠시 후 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authStateProvider, (previous, next) {
      if (previous?.value?.userId != next.value?.userId) {
        Navigator.pop(context, false);
      }
    });
    return PopScope(
      canPop: true,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  needsName ? '나만의 닉네임 만들기' : '우리 학교 찾기',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  needsName
                      ? '친구들에게 보여줄 닉네임을 설정해 주세요.'
                      : '급식 이야기를 나눌 학교를 선택해 주세요.',
                ),
                const SizedBox(height: 24),
                if (needsName) ...[
                  TextField(
                    controller: name,
                    enabled: !busy,
                    maxLength: 20,
                    maxLengthEnforcement: MaxLengthEnforcement.none,
                    decoration: InputDecoration(
                      labelText: '닉네임 입력',
                      errorText: touched
                          ? nicknameValidationError(name.text)
                          : null,
                    ),
                    onChanged: (_) => setState(() => touched = true),
                  ),
                  if (needsSchool) const SizedBox(height: 20),
                ],
                if (needsSchool)
                  SchoolSearchPicker(
                    enabled: !busy,
                    inlineSearch: true,
                    onChanged: (value) => setState(() => school = value),
                    onSearchPendingChanged: (value) =>
                        setState(() => pending = value),
                  ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed:
                      busy || (needsSchool && (school == null || pending))
                      ? null
                      : save,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(busy ? '저장 중…' : '설정 완료'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
