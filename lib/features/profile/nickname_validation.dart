import 'package:characters/characters.dart';

// Mirrors meal_private.text_ok for immediate feedback. The RPC enforces it.
final _unsafePublicName = RegExp(
  r'[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}|01[016789][- .]?[0-9]{3,4}[- .]?[0-9]{4}|https?://|씨발|시발|병신|개새끼|죽여',
  caseSensitive: false,
);

bool needsPublicNickname(String? name) =>
    name == null || name.trim().isEmpty || _unsafePublicName.hasMatch(name);

/// New/changed names only; unchanged legacy names remain valid.
String? nicknameValidationError(String raw, {String? previous}) {
  if (raw == previous) return null;
  final value = raw.trim();
  if (value.isEmpty ||
      value.characters.length > 20 ||
      value.contains(RegExp(r'[\x00-\x1f\x7f]'))) {
    return '닉네임은 공백을 제외한 1~20자로 입력해 주세요.';
  }
  if (_unsafePublicName.hasMatch(value)) {
    return '닉네임에 개인정보, 링크나 부적절한 표현은 사용할 수 없어요.';
  }
  return null;
}
