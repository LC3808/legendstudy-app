// 내신 LAB feature flag.
//
// `INTERNAL_LAB_PREVIEW` is a compile-time flag. OFF by default, so the shipping
// product keeps the existing 내신 LAB '준비 중' entry and NEVER shows fixture
// grades or analysis. Turn it on only for the 검수판 (review build):
//   flutter run --dart-define=INTERNAL_LAB_PREVIEW=true
// Widget tests exercise the screens directly regardless of this flag.
library;

const bool kInternalLabPreview = bool.fromEnvironment(
  'INTERNAL_LAB_PREVIEW',
);
