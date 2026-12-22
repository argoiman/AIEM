import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Token warna AIEM — Modern Royal Blue & Deep Navy System.
///
/// Dasar biru sangat lembut (`#F6F8FF`), kartu putih jernih (`#FFFFFF`),
/// tombol utama (`#245BCE`), Royal Blue (`#3979E8`), Classic Blue (`#2257B6`),
/// dan Deep Navy (`#102E66`).
class AppColors {
  AppColors._();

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

  /// Warna teks aksen di atas latar terang.
  static Color textOf(Color color) {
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

/// Skala tipografi Plus Jakarta Sans selaras dengan TARALOGI.
class AppText {
  AppText._();

  /// Angka/nilai menonjol (metrik, countdown, nominal) dengan tabular numerals.
  static TextStyle pixel({
    double size = 18,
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
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Judul & sub-judul.
  static TextStyle heading({
    double size = 20,
    Color color = AppColors.ink,
    FontWeight weight = FontWeight.w700,
    double height = 1.22,
  }) {
    return TextStyle(
      fontFamily: AppFonts.body,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: size >= 22 ? -0.4 : -0.2,
      height: height,
      color: color,
    );
  }

  /// Label kecil / metadata.
  static TextStyle mono({
    double size = 11.5,
    Color color = AppColors.muted,
    FontWeight weight = FontWeight.w600,
    double letterSpacing = 0,
  }) {
    return TextStyle(
      fontFamily: AppFonts.body,
      fontSize: size < 11.5 ? 11.5 : size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      height: 1.35,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static const TextStyle title = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 15.5,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.3,
    letterSpacing: -0.15,
  );

  static const TextStyle body = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 14.5,
    color: AppColors.ink700,
    height: 1.5,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 12.5,
    color: AppColors.muted,
    height: 1.4,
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

  /// Dekorasi wadah segmented bersih.
  static BoxDecoration insetDecoration({double radius = 16}) => BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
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
      colorScheme: colorScheme,
      fontFamily: AppFonts.body,
      scaffoldBackgroundColor: AppColors.paper,
      splashFactory: InkRipple.splashFactory,
      textTheme: const TextTheme(
        bodyLarge: AppText.body,
        bodyMedium: AppText.body,
        bodySmall: AppText.caption,
        titleMedium: AppText.title,
      ).apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) =>
            const Icon(Iconsax.arrow_left_2_copy, size: 22),
        closeButtonIconBuilder: (_) => const Icon(Iconsax.close_circle_copy),
        drawerButtonIconBuilder: (_) => const Icon(Iconsax.menu_1_copy),
        endDrawerButtonIconBuilder: (_) => const Icon(Iconsax.menu_1_copy),
      ),
      iconTheme: const IconThemeData(color: AppColors.ink, size: 22),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.paper,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppText.heading(size: 18),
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
        labelStyle:
            AppText.caption.copyWith(fontSize: 13.5, color: AppColors.ink700),
        floatingLabelStyle: AppText.caption.copyWith(
          fontSize: 13.5,
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
        hintStyle:
            AppText.caption.copyWith(fontSize: 14, color: AppColors.muted),
        errorStyle: AppText.caption.copyWith(color: AppColors.danger),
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
        titleTextStyle: AppText.heading(size: 18),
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
}
