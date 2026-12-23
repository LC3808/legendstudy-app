import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Local achievement tokens; never sets the application's global mode.
abstract final class BadgeExperienceTheme {
  static const background = Color(0xFF141619);
  static const foreground = Color(0xFFF5F5F5);
  static const secondary = Color(0xFF90959D);
  static const divider = Color(0xFF292D33);
  static const accent = Color(0xFFFFA300);
  static const systemUi = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: background,
    systemNavigationBarIconBrightness: Brightness.light,
  );
  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    fontFamily: 'Pretendard',
    brightness: Brightness.dark,
    scaffoldBackgroundColor: background,
    colorScheme: const ColorScheme.dark(
      surface: background,
      onSurface: foreground,
      onSurfaceVariant: secondary,
      primary: accent,
      onPrimary: background,
      outline: divider,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: background,
      foregroundColor: foreground,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: systemUi,
    ),
    dividerColor: divider,
    textTheme: ThemeData.dark().textTheme
        .apply(
          fontFamily: 'Pretendard',
          bodyColor: foreground,
          displayColor: foreground,
        )
        .copyWith(
          bodySmall: ThemeData.dark().textTheme.bodySmall?.copyWith(
            color: secondary,
            fontFamily: 'Pretendard',
          ),
          labelSmall: ThemeData.dark().textTheme.labelSmall?.copyWith(
            color: secondary,
            fontFamily: 'Pretendard',
          ),
        ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: accent,
      linearTrackColor: divider,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
    ),
  );
}
