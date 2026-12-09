import 'package:flutter/material.dart';

/// Palet warna AIEM — diadaptasi dari gaya visual GDGoC IPB:
/// kertas krem, tinta navy, aksen warna Google, sudut tajam,
/// dan bayangan keras (hard shadow) tanpa blur.
class AppColors {
  AppColors._();

  static const Color paper = Color(0xFFFAF9F2);
  static const Color paperDeep = Color(0xFFF4EFD9);
  static const Color ink = Color(0xFF172D43);
  static const Color muted = Color(0xFF596775);
  static const Color line = Color(0xFFD9DFD7);
  static const Color white = Color(0xFFFFFFFF);

  static const Color blue = Color(0xFF2464E8);
  static const Color googleBlue = Color(0xFF4285F4);
  static const Color green = Color(0xFF34A853);
  static const Color yellow = Color(0xFFFBBC05);
  static const Color red = Color(0xFFEA4335);

  /// Kuning gelap untuk teks di atas latar kuning muda (kontras cukup).
  static const Color yellowDeep = Color(0xFF8A6400);

  static const Color blueSoft = Color(0xFFE3ECFD);
  static const Color greenSoft = Color(0xFFDDF2E3);
  static const Color yellowSoft = Color(0xFFFEF3CD);
  static const Color redSoft = Color(0xFFFCE3E1);

  static const Color gridLine = Color(0x0E172D43);

  /// Urutan aksen untuk item berulang (divisi, kartu, ikon).
  static const List<Color> accents = [blue, red, yellow, green];

  static Color accentAt(int index) => accents[index % accents.length];

  static Color softOf(Color color) {
    if (color == blue || color == googleBlue) return blueSoft;
    if (color == green) return greenSoft;
    if (color == yellow) return yellowSoft;
    if (color == red) return redSoft;
    return paperDeep;
  }
}

/// Nama keluarga font, terdaftar di pubspec.yaml (file di `assets/fonts`).
class AppFonts {
  AppFonts._();

  static const String body = 'Poppins';
  static const String pixel = 'Silkscreen';
  static const String mono = 'SpaceMono';
  static const List<String> monoFallback = ['monospace'];
}

/// Gaya teks khas: judul piksel dan label mono.
class AppText {
  AppText._();

  static TextStyle pixel({
    double size = 18,
    Color color = AppColors.ink,
    double letterSpacing = 1.2,
    double height = 1.15,
  }) {
    return TextStyle(
      fontFamily: AppFonts.pixel,
      fontFamilyFallback: AppFonts.monoFallback,
      fontSize: size,
      fontWeight: FontWeight.w700,
      letterSpacing: letterSpacing,
      height: height,
      color: color,
    );
  }

  static TextStyle mono({
    double size = 11,
    Color color = AppColors.muted,
    FontWeight weight = FontWeight.w400,
    double letterSpacing = 1.4,
  }) {
    return TextStyle(
      fontFamily: AppFonts.mono,
      fontFamilyFallback: AppFonts.monoFallback,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  static const TextStyle title = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.3,
  );

  static const TextStyle body = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 13,
    color: AppColors.ink,
    height: 1.45,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 12,
    color: AppColors.muted,
    height: 1.4,
  );
}

class AppTheme {
  AppTheme._();

  static const double shadowOffset = 4;
  static const double borderWidth = 1.5;

  static const BorderSide inkBorder =
      BorderSide(color: AppColors.ink, width: borderWidth);

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.blue,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.blue,
      onPrimary: AppColors.white,
      secondary: AppColors.green,
      error: AppColors.red,
      surface: AppColors.paper,
      onSurface: AppColors.ink,
      outline: AppColors.ink,
    );

    const zeroShape = RoundedRectangleBorder(borderRadius: BorderRadius.zero);
    const inkShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.zero,
      side: BorderSide(color: AppColors.ink, width: 2),
    );

    OutlineInputBorder inputBorder(Color color, double width) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: AppFonts.body,
      scaffoldBackgroundColor: AppColors.paper,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      textTheme: const TextTheme(
        bodyMedium: AppText.body,
        bodySmall: AppText.caption,
        titleMedium: AppText.title,
      ).apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.paper,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppText.pixel(size: 16),
        shape: const Border(bottom: inkBorder),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: AppText.mono(size: 12, color: AppColors.muted),
        floatingLabelStyle: AppText.mono(size: 12, color: AppColors.blue),
        hintStyle: AppText.caption,
        border: inputBorder(AppColors.ink, borderWidth),
        enabledBorder: inputBorder(AppColors.ink, borderWidth),
        focusedBorder: inputBorder(AppColors.blue, 2),
        errorBorder: inputBorder(AppColors.red, borderWidth),
        focusedErrorBorder: inputBorder(AppColors.red, 2),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.paper,
        shape: inkShape,
        elevation: 0,
        titleTextStyle: AppText.pixel(size: 16),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.paper,
        modalBackgroundColor: AppColors.paper,
        elevation: 0,
        shape: Border(top: BorderSide(color: AppColors.ink, width: 2)),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.ink,
        behavior: SnackBarBehavior.floating,
        shape: zeroShape,
        contentTextStyle: TextStyle(
          fontFamily: AppFonts.body,
          color: AppColors.white,
          fontSize: 13,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: zeroShape,
        side: const BorderSide(color: AppColors.ink, width: 2),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.green
              : AppColors.white,
        ),
        checkColor: const WidgetStatePropertyAll(AppColors.white),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: const WidgetStatePropertyAll(AppColors.ink),
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.white
              : AppColors.ink,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.green
              : AppColors.paperDeep,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.blue,
        linearTrackColor: AppColors.paperDeep,
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: AppColors.paper,
        shape: inkShape,
        elevation: 0,
      ),
      datePickerTheme: const DatePickerThemeData(
        backgroundColor: AppColors.paper,
        shape: inkShape,
        elevation: 0,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.ink,
          shape: zeroShape,
          textStyle: const TextStyle(
            fontFamily: AppFonts.body,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.blue,
          foregroundColor: AppColors.white,
          elevation: 0,
          shape: inkShape,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          side: inkBorder,
          shape: zeroShape,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }
}
