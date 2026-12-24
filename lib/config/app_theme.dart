import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Token warna AIEM — Modern Royal Blue & Deep Navy System.
///
/// Dasar biru sangat lembut (`#F6F8FF`), kartu putih jernih (`#FFFFFF`),
/// tombol utama (`#245BCE`), Royal Blue (`#3979E8`), Classic Blue (`#2257B6`),
/// dan Deep Navy (`#102E66`).
class AppColors {
  AppColors._();

  /// Status tema gelap aktif (diperbarui otomatis oleh AIEMApp / AppPreferencesController).
  static bool darkMode = false;

  // ---- Palet Mode Gelap (Deep Navy Midnight — judul putih, teks isi abu-abu terang) ----
  static const Color darkPaper = Color(0xFF0B1324);
  static const Color darkCard = Color(0xFF121E36);
  static const Color darkSurface = Color(0xFF1A2947);
  static const Color darkLine = Color(0xFF283C63);
  static const Color darkDivider = Color(0xFF1E3052);
  static const Color darkInk = Color(0xFFFFFFFF);
  static const Color darkInk700 = Color(0xFFCBD5E1);
  static const Color darkMuted = Color(0xFF94A3B8);
  static const Color darkSubtle = Color(0xFF64748B);
  static const Color darkPrimarySoft = Color(0xFF1B2E54);

  static Color get adaptivePaper => darkMode ? darkPaper : paper;
  static Color get adaptiveCard => darkMode ? darkCard : white;
  static Color get adaptiveSurface => darkMode ? darkSurface : surface;
  static Color get adaptiveLine => darkMode ? darkLine : line;
  static Color get adaptiveDivider => darkMode ? darkDivider : divider;
  static Color get adaptiveInk => darkMode ? darkInk : ink;
  static Color get adaptiveInk700 => darkMode ? darkInk700 : ink700;
  static Color get adaptiveMuted => darkMode ? darkMuted : muted;

  // ---- Fondasi Bersih & Modern ----
  /// Latar aplikasi (`#F6F8FF`).
  static const Color paper = Color(0xFFF6F8FF);

  /// Permukaan sekunder lembut.
  static const Color surface = Color(0xFFECF1FF);

  /// Isi lembut untuk kotak kecil di atas kartu.
  static const Color paperDeep = Color(0xFFE1E9FC);

  /// Teks utama (Deep Navy `#102E66`).
  static const Color ink = Color(0xFF102E66);

  /// Teks sub-judul / paragraf (cool slate navy).
  static const Color ink700 = Color(0xFF2B4470);

  /// Teks sekunder (muted steel blue).
  static const Color muted = Color(0xFF5C7299);

  /// Teks redup (placeholder, meta).
  static const Color subtle = Color(0xFF8B9EC0);

  /// Garis tepi komponen.
  static const Color line = Color(0xFFDCE5F7);

  /// Pemisah halus di dalam daftar.
  static const Color divider = Color(0xFFE6EEFA);

  static const Color white = Color(0xFFFFFFFF);

  // ---- Merek (Royal Blue, Classic Blue, Deep Navy) ----
  /// Royal Blue (`#3979E8`): sorotan hero, aksen terang, highlight.
  static const Color royalBlue = Color(0xFF3979E8);

  /// Classic Blue (`#2257B6`): gradien tengah, state ditekan.
  static const Color classicBlue = Color(0xFF2257B6);

  /// Deep Navy (`#102E66`): teks aksen gelap & ujung gradasi hero.
  static const Color deepNavy = Color(0xFF102E66);

  /// Tombol utama (`#245BCE`): aksi penting, navigasi aktif, progres kunci.
  static const Color primary = Color(0xFF245BCE);

  /// Classic Blue (`#2257B6`): state ditekan / gradien tengah.
  static const Color primaryStrong = Color(0xFF2257B6);

  /// Deep Navy (`#102E66`): teks aksen di atas latar terang.
  static const Color primaryDeep = Color(0xFF102E66);

  /// Deep Navy (`#102E66`) untuk ujung gradasi hero.
  static const Color heroDeep = Color(0xFF102E66);

  /// Aksen sekunder teal modern yang serasi dengan palet biru.
  static const Color secondary = Color(0xFF1F9D8B);
  static const Color teal = Color(0xFF1F9D8B);

  /// Deep Navy (`#102E66`).
  static const Color navy = Color(0xFF102E66);

  /// Aksi utama (CTA).
  static const Color accent = primary;

  // ---- Pastel pendukung (wadah ikon & sorotan halus) ----
  static const Color sage = Color(0xFFE6F7F4);
  static const Color peach = Color(0xFFFDEEEE);
  static const Color butter = Color(0xFFFEF6E6);
  static const Color sky = Color(0xFFEBF1FF);

  // ---- Semantik ----
  /// Bahaya / error.
  static const Color danger = Color(0xFFD64550);

  /// Peringatan / sorotan.
  static const Color warning = Color(0xFFE08E26);

  /// Sukses / selesai.
  static const Color success = Color(0xFF1F9D6B);

  /// Informasi.
  static const Color info = royalBlue;

  // Versi gelap untuk teks di atas latar terang.
  static const Color accentDeep = primaryDeep;
  static const Color warningDeep = Color(0xFF94580D);
  static const Color successDeep = Color(0xFF146646);
  static const Color dangerDeep = Color(0xFF9E2A33);

  // Latar lembut tiap semantik.
  static const Color primarySoft = Color(0xFFEBF1FF);
  static const Color primaryTint = Color(0xFFD4E2FC);
  static const Color tealSoft = Color(0xFFE6F7F4);
  static const Color accentSoft = primarySoft;
  static const Color dangerSoft = Color(0xFFFDEEEE);
  static const Color warningSoft = Color(0xFFFEF6E6);
  static const Color successSoft = Color(0xFFE7F7F0);

  static const Color gridLine = Color(0x0A102E66);

  /// Latar kontrol netral (segmented, tombol sekunder).
  static const Color surfaceMuted = Color(0xFFECF1FF);

  /// Gradasi hero Royal Blue → Classic Blue → Deep Navy.
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3979E8), Color(0xFF2257B6), Color(0xFF102E66)],
  );

  /// Gradasi biru lembut (untuk kartu fitur / komunikasi).
  static const LinearGradient warmCaramelGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3979E8), Color(0xFF245BCE)],
  );

  /// Urutan aksen dekoratif untuk item berulang (kartu proyek).
  static const List<Color> accents = [
    primary,
    royalBlue,
    teal,
    classicBlue,
  ];

  static Color accentAt(int index) => accents[index % accents.length];

  /// Palet identitas divisi & orang: modern, jernih & selaras dengan Royal Blue.
  static const List<Color> identity = [
    Color(0xFF245BCE), // primary button blue
    Color(0xFF3979E8), // royal blue
    Color(0xFF1F9D8B), // teal
    Color(0xFF2257B6), // classic blue
    Color(0xFF1F9D6B), // emerald
    Color(0xFF5B5CE6), // indigo
    Color(0xFFE08E26), // amber
    Color(0xFF2B8CBE), // ocean blue
    Color(0xFF7B61FF), // violet
    Color(0xFF102E66), // deep navy
  ];

  /// Pasangan gelap [identity] untuk teks di latar terang.
  static const List<Color> identityDeep = [
    Color(0xFF102E66),
    Color(0xFF1B4B9E),
    Color(0xFF126358),
    Color(0xFF102E66),
    Color(0xFF146646),
    Color(0xFF35369E),
    Color(0xFF94580D),
    Color(0xFF1A5B7D),
    Color(0xFF4C35B5),
    Color(0xFF102E66),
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

  /// Warna teks/ikon di atas blok berwarna [color].
  static Color onAccent(Color color) {
    final l = color.computeLuminance();
    final onWhite = 1.05 / (l + 0.05);
    final onInk = (l + 0.05) / (_inkLuminance + 0.05);
    return onWhite >= onInk ? white : ink;
  }

  /// Warna teks aksen di atas latar aktif (terang / gelap).
  static Color textOf(Color color) {
    if (darkMode) {
      if (color == primary || color == navy || color == primaryDeep) {
        return const Color(0xFF8AB4FF);
      }
      if (color == warning) return const Color(0xFFFFCA74);
      if (color == success) return const Color(0xFF6EE7B7);
      if (color == danger) return const Color(0xFFFF8E96);
      if (color == secondary || color == teal) return const Color(0xFF6CE5D3);
      if (color == muted || color == ink) return darkInk700;
      return Color.alphaBlend(white.withValues(alpha: 0.35), color);
    }
    if (color == warning) return warningDeep;
    if (color == success) return successDeep;
    if (color == danger) return dangerDeep;
    if (color == muted) return ink700;
    if (color == primary) return primaryDeep;
    if (color == secondary || color == teal) return const Color(0xFF235C4B);
    final i = identity.indexOf(color);
    if (i >= 0) return identityDeep[i];
    return color;
  }

  /// Latar pastel lembut untuk wadah ikon.
  static Color pastelOf(Color color) {
    if (darkMode) {
      return Color.alphaBlend(color.withValues(alpha: 0.22), darkCard);
    }
    if (color == primary || color == navy) return primarySoft;
    if (color == secondary || color == teal) return tealSoft;
    if (color == success) return successSoft;
    if (color == warning) return warningSoft;
    if (color == danger) return dangerSoft;
    if (color == muted || color == ink) return surface;
    if (identity.contains(color)) {
      return Color.alphaBlend(color.withValues(alpha: 0.14), white);
    }
    return primarySoft;
  }

  /// Latar lembut untuk [color] (wadah ikon, tag).
  static Color softOf(Color color) {
    if (darkMode) {
      return Color.alphaBlend(color.withValues(alpha: 0.20), darkCard);
    }
    if (color == primary) return primarySoft;
    if (color == secondary || color == teal) return tealSoft;
    if (color == navy) return primarySoft;
    if (color == success) return successSoft;
    if (color == warning) return warningSoft;
    if (color == danger) return dangerSoft;
    if (identity.contains(color)) {
      return Color.alphaBlend(color.withValues(alpha: 0.12), white);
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

  Color get textColor => AppColors.textOf(color);
}

/// Nama keluarga font, terdaftar di pubspec.yaml (`assets/fonts`).
class AppFonts {
  AppFonts._();

  /// Plus Jakarta Sans — bersih, modern, selaras dengan TARALOGI.
  static const String body = 'PlusJakartaSans';
  static const String pixel = 'Silkscreen';
  static const String mono = 'SpaceMono';
  static const List<String> monoFallback = ['monospace'];
}

/// Skala spasi 4 / 8 / 12 / 16 / 20 / 24 / 32 / 40.
class AppSpace {
  AppSpace._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double section = 28;
  static const double xxxl = 32;
  static const double huge = 40;

  /// Padding horizontal layar mobile (20 px sesuai TARALOGI).
  static const double screen = 20;

  /// Padding standar daftar halaman (ruang bawah lega untuk Floating Bottom Nav).
  static const EdgeInsets page = EdgeInsets.fromLTRB(screen, 14, screen, 114);
}

/// Skala tipografi Plus Jakarta Sans yang lebih besar, jelas, & adaptif gelap/terang.
class AppText {
  AppText._();

  static Color _resolve(Color color) {
    if (!AppColors.darkMode) return color;
    if (color == AppColors.ink || color == AppColors.navy || color == AppColors.primaryDeep) {
      return AppColors.darkInk;
    }
    if (color == AppColors.ink700) return AppColors.darkInk700;
    if (color == AppColors.muted || color == AppColors.subtle) {
      return AppColors.darkMuted;
    }
    return color;
  }

  /// Angka/nilai menonjol (metrik, countdown, nominal) dengan tabular numerals.
  static TextStyle pixel({
    double size = 19,
    Color color = AppColors.ink,
    double letterSpacing = -0.3,
    double height = 1.15,
  }) {
    return TextStyle(
      fontFamily: AppFonts.body,
      fontSize: size,
      fontWeight: FontWeight.w800,
      letterSpacing: letterSpacing,
      height: height,
      color: _resolve(color),
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Judul & sub-judul.
  static TextStyle heading({
    double size = 21,
    Color color = AppColors.ink,
    FontWeight weight = FontWeight.w700,
    double height = 1.24,
  }) {
    return TextStyle(
      fontFamily: AppFonts.body,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: size >= 22 ? -0.4 : -0.2,
      height: height,
      color: _resolve(color),
    );
  }

  /// Label kecil / metadata.
  static TextStyle mono({
    double size = 12.0,
    Color color = AppColors.muted,
    FontWeight weight = FontWeight.w600,
    double letterSpacing = 0,
  }) {
    return TextStyle(
      fontFamily: AppFonts.body,
      fontSize: size < 12.0 ? 12.0 : size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      height: 1.35,
      color: _resolve(color),
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle get title => TextStyle(
        fontFamily: AppFonts.body,
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
        color: AppColors.adaptiveInk,
        height: 1.32,
        letterSpacing: -0.15,
      );

  static TextStyle get body => TextStyle(
        fontFamily: AppFonts.body,
        fontSize: 15.5,
        color: AppColors.adaptiveInk700,
        height: 1.52,
      );

  static TextStyle get caption => TextStyle(
        fontFamily: AppFonts.body,
        fontSize: 13.5,
        color: AppColors.adaptiveMuted,
        height: 1.42,
      );
}

/// Jenis permukaan kartu.
enum ClaySurface {
  flat,
  raised,
  inset,
}

class AppTheme {
  AppTheme._();

  // ---- Radius (TARALOGI scale) ----
  static const double radiusSmall = 10;
  static const double radiusControl = 14;
  static const double radiusIcon = 14;
  static const double radiusCard = 22;
  static const double radiusFeature = 26;
  static const double radiusHero = 26;
  static const double radiusSheet = 30;
  static const double radiusChip = 999;

  static const double shadowOffset = 4;
  static const double borderWidth = 1;

  static const BorderSide inkBorder =
      BorderSide(color: AppColors.line, width: borderWidth);

  /// Bayangan kartu modern ultra-bersih (nuansa Deep Navy).
  static List<BoxShadow> softShadow([Color color = AppColors.ink]) => [
        BoxShadow(
          color: color == AppColors.primary
              ? AppColors.primary.withValues(alpha: 0.28)
              : const Color(0xFF102E66).withValues(alpha: 0.075),
          blurRadius: color == AppColors.primary ? 24 : 26,
          offset: Offset(0, color == AppColors.primary ? 10 : 8),
        ),
      ];

  /// Bayangan mengambang untuk Floating Bottom Nav.
  static List<BoxShadow> floatingShadow = [
    BoxShadow(
      color: const Color(0xFF102E66).withValues(alpha: 0.14),
      blurRadius: 34,
      offset: const Offset(0, 12),
    ),
  ];

  /// Bayangan lembut untuk permukaan kartu standar.
  static const List<BoxShadow> flatShadow = [
    BoxShadow(
      color: Color(0x10102E66),
      blurRadius: 20,
      offset: Offset(0, 6),
    ),
  ];

  /// Dekorasi wadah segmented bersih (adaptif gelap/terang).
  static BoxDecoration insetDecoration({double radius = 16}) => BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: AppColors.adaptiveSurface,
        border: Border.all(color: AppColors.adaptiveLine),
      );

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: AppColors.white,
      secondary: AppColors.teal,
      onSecondary: AppColors.white,
      error: AppColors.danger,
      surface: AppColors.white,
      onSurface: AppColors.ink,
      outline: AppColors.line,
    );

    RoundedRectangleBorder rounded(double r) =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));

    OutlineInputBorder inputBorder(Color color, double width) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusControl),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      fontFamily: AppFonts.body,
      scaffoldBackgroundColor: AppColors.paper,
      cardColor: AppColors.white,
      canvasColor: AppColors.white,
      splashFactory: InkRipple.splashFactory,
      textTheme: const TextTheme(
        bodyLarge: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 15.5,
          color: AppColors.ink700,
          height: 1.52,
        ),
        bodyMedium: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 15.5,
          color: AppColors.ink700,
          height: 1.52,
        ),
        bodySmall: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 13.5,
          color: AppColors.muted,
          height: 1.42,
        ),
        titleMedium: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 16.5,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          height: 1.32,
        ),
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) =>
            const Icon(Iconsax.arrow_left_2_copy, size: 22),
        closeButtonIconBuilder: (_) => const Icon(Iconsax.close_circle_copy),
        drawerButtonIconBuilder: (_) => const Icon(Iconsax.menu_1_copy),
        endDrawerButtonIconBuilder: (_) => const Icon(Iconsax.menu_1_copy),
      ),
      iconTheme: const IconThemeData(color: AppColors.ink, size: 22),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.paper,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.paper,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        labelStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 14,
          color: AppColors.ink700,
        ),
        floatingLabelStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 14,
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 14.5,
          color: AppColors.muted,
        ),
        errorStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 13,
          color: AppColors.danger,
        ),
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
        border: inputBorder(AppColors.line, 1),
        enabledBorder: inputBorder(AppColors.line, 1),
        focusedBorder: inputBorder(AppColors.primary, 1.8),
        errorBorder: inputBorder(AppColors.danger, 1.2),
        focusedErrorBorder: inputBorder(AppColors.danger, 1.8),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.white,
        shape: rounded(radiusHero),
        elevation: 0,
        titleTextStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.white,
        modalBackgroundColor: AppColors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusSheet)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        behavior: SnackBarBehavior.floating,
        shape: rounded(16),
        contentTextStyle: const TextStyle(
          fontFamily: AppFonts.body,
          color: AppColors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: rounded(6),
        side: const BorderSide(color: AppColors.subtle, width: 1.6),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.white,
        ),
        checkColor: const WidgetStatePropertyAll(AppColors.white),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        thumbColor: const WidgetStatePropertyAll(AppColors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.line,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.primarySoft,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.white,
        shape: rounded(18),
        elevation: 8,
        shadowColor: const Color(0xFF102E66).withValues(alpha: 0.14),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.white,
        shape: rounded(radiusHero),
        elevation: 0,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          shape: rounded(radiusControl),
          minimumSize: const Size(48, 44),
          textStyle: const TextStyle(
            fontFamily: AppFonts.body,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.white,
          elevation: 0,
          shape: rounded(16),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          textStyle: const TextStyle(
            fontFamily: AppFonts.body,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryDeep,
          side: inkBorder,
          shape: rounded(16),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: AppFonts.body,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  /// Tema Gelap AIEM — Deep Navy Midnight & Royal Blue yang konsisten dan nyaman di mata.
  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.royalBlue,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.royalBlue,
      onPrimary: AppColors.white,
      secondary: AppColors.teal,
      onSecondary: AppColors.white,
      error: const Color(0xFFFF6B76),
      surface: AppColors.darkCard,
      onSurface: AppColors.darkInk,
      outline: AppColors.darkLine,
    );

    RoundedRectangleBorder rounded(double r) =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));

    OutlineInputBorder inputBorder(Color color, double width) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusControl),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      fontFamily: AppFonts.body,
      scaffoldBackgroundColor: AppColors.darkPaper,
      cardColor: AppColors.darkCard,
      canvasColor: AppColors.darkCard,
      splashFactory: InkRipple.splashFactory,
      textTheme: const TextTheme(
        bodyLarge: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 15.5,
          color: AppColors.darkInk700,
          height: 1.52,
        ),
        bodyMedium: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 15.5,
          color: AppColors.darkInk700,
          height: 1.52,
        ),
        bodySmall: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 13.5,
          color: AppColors.darkMuted,
          height: 1.42,
        ),
        titleMedium: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 16.5,
          fontWeight: FontWeight.w700,
          color: AppColors.darkInk,
          height: 1.32,
        ),
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) =>
            const Icon(Iconsax.arrow_left_2_copy, size: 22),
        closeButtonIconBuilder: (_) => const Icon(Iconsax.close_circle_copy),
        drawerButtonIconBuilder: (_) => const Icon(Iconsax.menu_1_copy),
        endDrawerButtonIconBuilder: (_) => const Icon(Iconsax.menu_1_copy),
      ),
      iconTheme: const IconThemeData(color: AppColors.darkInk, size: 22),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkPaper,
        foregroundColor: AppColors.darkInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: AppColors.darkInk,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkDivider,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurface,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        labelStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 14,
          color: AppColors.darkInk700,
        ),
        floatingLabelStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 14,
          color: Color(0xFF8AB4FF),
          fontWeight: FontWeight.w600,
        ),
        hintStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 14.5,
          color: AppColors.darkMuted,
        ),
        errorStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 13,
          color: Color(0xFFFF8E96),
        ),
        prefixIconColor: AppColors.darkMuted,
        suffixIconColor: AppColors.darkMuted,
        border: inputBorder(AppColors.darkLine, 1),
        enabledBorder: inputBorder(AppColors.darkLine, 1),
        focusedBorder: inputBorder(AppColors.royalBlue, 1.8),
        errorBorder: inputBorder(const Color(0xFFFF6B76), 1.2),
        focusedErrorBorder: inputBorder(const Color(0xFFFF6B76), 1.8),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.darkCard,
        shape: rounded(radiusHero),
        elevation: 0,
        titleTextStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: AppColors.darkInk,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.darkCard,
        modalBackgroundColor: AppColors.darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusSheet)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.darkSurface,
        behavior: SnackBarBehavior.floating,
        shape: rounded(16),
        contentTextStyle: const TextStyle(
          fontFamily: AppFonts.body,
          color: AppColors.darkInk,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.darkSurface,
        selectedColor: AppColors.royalBlue.withValues(alpha: 0.28),
        labelStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 13.5,
          color: AppColors.darkInk,
        ),
        side: const BorderSide(color: AppColors.darkLine),
        shape: rounded(12),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: rounded(6),
        side: const BorderSide(color: AppColors.darkSubtle, width: 1.6),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.royalBlue
              : AppColors.darkSurface,
        ),
        checkColor: const WidgetStatePropertyAll(AppColors.white),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        thumbColor: const WidgetStatePropertyAll(AppColors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.royalBlue
              : AppColors.darkLine,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.royalBlue,
        linearTrackColor: AppColors.darkPrimarySoft,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.darkCard,
        shape: rounded(18),
        elevation: 8,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.darkCard,
        shape: rounded(radiusHero),
        elevation: 0,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: const Color(0xFF8AB4FF),
          shape: rounded(radiusControl),
          minimumSize: const Size(48, 44),
          textStyle: const TextStyle(
            fontFamily: AppFonts.body,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.royalBlue,
          foregroundColor: AppColors.white,
          elevation: 0,
          shape: rounded(16),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          textStyle: const TextStyle(
            fontFamily: AppFonts.body,
            fontWeight: FontWeight.w700,
            fontSize: 15.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkInk,
          side: const BorderSide(color: AppColors.darkLine, width: borderWidth),
          shape: rounded(16),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: AppFonts.body,
            fontWeight: FontWeight.w700,
            fontSize: 15.5,
          ),
        ),
      ),
    );
  }
}
