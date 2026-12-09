import 'package:flutter/material.dart';
import 'package:pixelarticons/pixel.dart';

/// Palet warna AIEM: biru royal sebagai warna dominan, oranye hangat untuk
/// ajakan bertindak (CTA), latar putih keabu-abuan, dan teks slate gelap —
/// tetap dengan sudut tajam dan bayangan keras (hard shadow) ala piksel.
class AppColors {
  AppColors._();

  // ---- Latar & teks ----
  /// Latar belakang utama.
  static const Color paper = Color(0xFFF8FAFC);
  static const Color paperDeep = Color(0xFFEEF2F7);

  /// Teks utama, garis tepi, dan bayangan keras.
  static const Color ink = Color(0xFF1E293B);
  static const Color muted = Color(0xFF64748B);
  static const Color line = Color(0xFFE2E8F0);
  static const Color white = Color(0xFFFFFFFF);

  // ---- Warna merek ----
  /// Warna utama (dominan): navigasi aktif, header, tautan, fokus.
  static const Color primary = Color(0xFF2563EB);

  /// Warna aksen untuk CTA (tombol aksi utama).
  static const Color accent = Color(0xFFF97316);

  // ---- Warna status ----
  /// Bahaya, terlambat, progres rendah.
  static const Color danger = Color(0xFFE11D48);

  /// Peringatan, progres lumayan.
  static const Color warning = Color(0xFFFACC15);

  /// Sukses, selesai, progres bagus.
  static const Color success = Color(0xFF16A34A);

  // Versi gelap untuk teks di atas latar terang (kontras cukup).
  static const Color accentDeep = Color(0xFFC2410C);
  static const Color warningDeep = Color(0xFF854D0E);
  static const Color successDeep = Color(0xFF15803D);

  static const Color primarySoft = Color(0xFFDBEAFE);
  static const Color accentSoft = Color(0xFFFFEDD5);
  static const Color dangerSoft = Color(0xFFFFE4E6);
  static const Color warningSoft = Color(0xFFFEF9C3);
  static const Color successSoft = Color(0xFFDCFCE7);

  static const Color gridLine = Color(0x0E1E293B);

  /// Urutan aksen dekoratif untuk item berulang (strip, langkah, kartu).
  static const List<Color> accents = [primary, accent, warning, success];

  static Color accentAt(int index) => accents[index % accents.length];

  /// Palet identitas: warna khusus untuk tiap divisi dan tiap orang.
  /// Urutan disusun agar warna yang berdekatan saling kontras; mawar
  /// (mirip merah bahaya) sengaja ditaruh paling akhir.
  static const List<Color> identity = [
    Color(0xFF3B82F6), // biru
    Color(0xFFF97316), // oranye
    Color(0xFF10B981), // zamrud
    Color(0xFF8B5CF6), // ungu
    Color(0xFF06B6D4), // sian
    Color(0xFFD946EF), // fuchsia
    Color(0xFFF59E0B), // amber
    Color(0xFF14B8A6), // teal
    Color(0xFFEC4899), // pink
    Color(0xFF6366F1), // indigo
    Color(0xFF84CC16), // lime
    Color(0xFFF43F5E), // mawar
  ];

  /// Pasangan gelap [identity] untuk teks di latar terang.
  static const List<Color> identityDeep = [
    Color(0xFF1D4ED8),
    Color(0xFFC2410C),
    Color(0xFF047857),
    Color(0xFF6D28D9),
    Color(0xFF0E7490),
    Color(0xFFA21CAF),
    Color(0xFFB45309),
    Color(0xFF0F766E),
    Color(0xFFBE185D),
    Color(0xFF4338CA),
    Color(0xFF4D7C0F),
    Color(0xFFBE123C),
  ];

  static Color identityAt(int index) => identity[index % identity.length];

  /// Warna identitas stabil untuk satu orang (dari id/nama).
  static Color personColor(String seed) {
    var hash = 0;
    for (final unit in seed.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return identityAt(hash);
  }

  static final double _inkLuminance = ink.computeLuminance();

  /// Warna teks/ikon di atas blok berwarna [color]: dipilih yang paling
  /// kontras antara putih dan tinta.
  static Color onAccent(Color color) {
    final l = color.computeLuminance();
    final onWhite = 1.05 / (l + 0.05);
    final onInk = (l + 0.05) / (_inkLuminance + 0.05);
    return onWhite >= onInk ? white : ink;
  }

  /// Warna teks aksen di atas latar terang (kertas/soft).
  static Color textOf(Color color) {
    if (color == accent) return accentDeep;
    if (color == warning) return warningDeep;
    if (color == success) return successDeep;
    final i = identity.indexOf(color);
    if (i >= 0) return identityDeep[i];
    return color;
  }

  static Color softOf(Color color) {
    if (color == primary) return primarySoft;
    if (color == accent) return accentSoft;
    if (color == success) return successSoft;
    if (color == warning) return warningSoft;
    if (color == danger) return dangerSoft;
    if (identity.contains(color)) {
      return Color.alphaBlend(color.withValues(alpha: 0.14), white);
    }
    return paperDeep;
  }
}

/// Ambang warna progres yang dipakai di seluruh aplikasi:
/// merah < 40% (rendah), kuning 40–69% (lumayan), hijau ≥ 70% (bagus).
enum ProgressLevel {
  rendah('Rendah', AppColors.danger),
  lumayan('Lumayan', AppColors.warning),
  bagus('Bagus', AppColors.success);

  const ProgressLevel(this.label, this.color);

  final String label;
  final Color color;

  static const double lumayanMin = 40;
  static const double bagusMin = 70;

  /// [percent] dalam skala 0–100.
  static ProgressLevel of(double percent) {
    if (percent >= bagusMin) return bagus;
    if (percent >= lumayanMin) return lumayan;
    return rendah;
  }

  /// Warna teks di latar terang: kuning diganti kuning gelap agar terbaca.
  Color get textColor => AppColors.textOf(color);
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

  /// Judul & sub-judul: Poppins tebal, lebih besar agar mudah dibaca.
  static TextStyle heading({
    double size = 20,
    Color color = AppColors.ink,
    FontWeight weight = FontWeight.w700,
    double height = 1.25,
  }) {
    return TextStyle(
      fontFamily: AppFonts.body,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: 0,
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
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: AppColors.white,
      secondary: AppColors.success,
      error: AppColors.danger,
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
      // Ikon bawaan (tombol kembali/tutup/menu) ikut bergaya piksel.
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(Pixel.chevronleft, size: 30),
        closeButtonIconBuilder: (_) => const Icon(Pixel.close),
        drawerButtonIconBuilder: (_) => const Icon(Pixel.menu),
        endDrawerButtonIconBuilder: (_) => const Icon(Pixel.menu),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.paper,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppText.heading(size: 19),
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
        floatingLabelStyle: AppText.mono(size: 12, color: AppColors.primary),
        hintStyle: AppText.caption,
        border: inputBorder(AppColors.ink, borderWidth),
        enabledBorder: inputBorder(AppColors.ink, borderWidth),
        focusedBorder: inputBorder(AppColors.primary, 2),
        errorBorder: inputBorder(AppColors.danger, borderWidth),
        focusedErrorBorder: inputBorder(AppColors.danger, 2),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.paper,
        shape: inkShape,
        elevation: 0,
        titleTextStyle: AppText.heading(size: 19),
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
              ? AppColors.success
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
              ? AppColors.success
              : AppColors.paperDeep,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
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
          backgroundColor: AppColors.primary,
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
