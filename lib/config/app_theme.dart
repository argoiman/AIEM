import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Token warna AIEM (DESIGN-2 — Refined Operational Claymorphism).
///
/// Sistem netral terlebih dahulu: latar abu kebiruan, permukaan putih,
/// navy & biru sebagai identitas merek, pastel hanya sebagai aksen kecil
/// (wadah ikon, sorotan), dan warna semantik yang konsisten di semua modul.
class AppColors {
  AppColors._();

  // ---- Fondasi ----
  /// Latar aplikasi.
  static const Color paper = Color(0xFFEEF0F5);

  /// Permukaan primer (sumur/kontrol di atas kartu putih).
  static const Color surface = Color(0xFFF6F7FB);

  /// Isi lembut untuk kotak kecil di atas kartu (jam, chip netral).
  static const Color paperDeep = Color(0xFFF1F3F7);

  /// Teks utama.
  static const Color ink = Color(0xFF303846);

  /// Teks sekunder.
  static const Color muted = Color(0xFF737E8E);

  /// Teks redup (placeholder, meta sangat sekunder).
  static const Color subtle = Color(0xFF929BA9);

  /// Garis tepi komponen.
  static const Color line = Color(0xFFE3E7EE);

  /// Pemisah halus di dalam daftar.
  static const Color divider = Color(0xFFEAEDF2);

  static const Color white = Color(0xFFFFFFFF);

  // ---- Merek ----
  /// Navy utama: navigasi, permukaan hero, aksi terpenting.
  static const Color navy = Color(0xFF172B4D);

  /// Biru utama: tautan, fokus, status terpilih.
  static const Color primary = Color(0xFF3569A8);

  /// Biru sekunder.
  static const Color secondary = Color(0xFF557EAD);

  /// Aksi utama (CTA). Sengaja navy — DESIGN-2: navy/biru untuk aksi
  /// penting, bukan warna acak.
  static const Color accent = navy;

  // ---- Pastel pendukung (aksen kecil, bukan latar halaman) ----
  static const Color sage = Color(0xFFBFE3C6);
  static const Color peach = Color(0xFFFFD9C2);
  static const Color butter = Color(0xFFFFE9B0);
  static const Color sky = Color(0xFFC9E4F6);

  // ---- Semantik ----
  /// Bahaya / terlambat / progres rendah.
  static const Color danger = Color(0xFFC2413A);

  /// Peringatan (amber terkendali) / progres lumayan.
  static const Color warning = Color(0xFFD08A1E);

  /// Sukses / selesai / progres bagus (hijau redup, kontras cukup).
  static const Color success = Color(0xFF2E7D4F);

  /// Informasi.
  static const Color info = primary;

  // Versi gelap untuk teks di atas latar terang.
  static const Color accentDeep = navy;
  static const Color warningDeep = Color(0xFF8A5A0B);
  static const Color successDeep = Color(0xFF226140);
  static const Color dangerDeep = Color(0xFFA2332D);

  // Latar lembut tiap semantik.
  static const Color primarySoft = Color(0xFFE3EEF9);
  static const Color accentSoft = Color(0xFFE6EAF1);
  static const Color dangerSoft = Color(0xFFFBE7E5);
  static const Color warningSoft = Color(0xFFFFF3D6);
  static const Color successSoft = Color(0xFFE3F3E7);

  static const Color gridLine = Color(0x0E303846);

  /// Latar kontrol netral (segmented, tombol sekunder).
  static const Color surfaceMuted = Color(0xFFE9ECF2);

  /// Urutan aksen dekoratif untuk item berulang (ikon kartu proyek).
  static const List<Color> accents = [primary, warning, success, secondary];

  static Color accentAt(int index) => accents[index % accents.length];

  /// Palet identitas divisi & orang: nada redup yang tetap mudah dibedakan
  /// (bukan pelangi jenuh). Merah sengaja dihindari agar tak tertukar
  /// dengan status bahaya.
  static const List<Color> identity = [
    Color(0xFF3569A8), // biru merek
    Color(0xFFC0743F), // tanah liat
    Color(0xFF3F8A62), // sage tua
    Color(0xFF6E62A6), // violet redup
    Color(0xFF2F8794), // teal
    Color(0xFFB08326), // oker
    Color(0xFFA35A78), // mawar redup
    Color(0xFF55708F), // batu tulis
    Color(0xFF7A8B3A), // zaitun
    Color(0xFF8A5B3C), // cokelat
  ];

  /// Pasangan gelap [identity] untuk teks di latar terang.
  static const List<Color> identityDeep = [
    Color(0xFF28548A),
    Color(0xFF9A5A2E),
    Color(0xFF2F6C4C),
    Color(0xFF574D88),
    Color(0xFF236A75),
    Color(0xFF86621A),
    Color(0xFF85465F),
    Color(0xFF425A75),
    Color(0xFF5D6B2A),
    Color(0xFF6E4630),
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

  static final double _inkLuminance = navy.computeLuminance();

  /// Warna teks/ikon di atas blok berwarna [color]: dipilih yang paling
  /// kontras antara putih dan navy.
  static Color onAccent(Color color) {
    final l = color.computeLuminance();
    final onWhite = 1.05 / (l + 0.05);
    final onInk = (l + 0.05) / (_inkLuminance + 0.05);
    return onWhite >= onInk ? white : navy;
  }

  /// Warna teks aksen di atas latar terang.
  static Color textOf(Color color) {
    if (color == warning) return warningDeep;
    if (color == success) return successDeep;
    if (color == danger) return dangerDeep;
    if (color == muted) return ink;
    if (color == primary) return const Color(0xFF28548A);
    final i = identity.indexOf(color);
    if (i >= 0) return identityDeep[i];
    return color;
  }

  /// Latar pastel untuk wadah ikon (sage/peach/butter/sky sesuai makna).
  static Color pastelOf(Color color) {
    if (color == primary || color == secondary || color == navy) return sky;
    if (color == success) return sage;
    if (color == warning) return butter;
    if (color == danger) return dangerSoft;
    if (color == muted || color == ink) return surface;
    if (identity.contains(color)) {
      return Color.alphaBlend(color.withValues(alpha: 0.18), white);
    }
    return sky;
  }

  /// Latar lembut untuk [color] (wadah ikon, tag).
  static Color softOf(Color color) {
    if (color == primary || color == secondary) return primarySoft;
    if (color == navy) return accentSoft;
    if (color == success) return successSoft;
    if (color == warning) return warningSoft;
    if (color == danger) return dangerSoft;
    if (identity.contains(color)) {
      return Color.alphaBlend(color.withValues(alpha: 0.13), white);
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

  /// Plus Jakarta Sans — modern, profesional, angka mudah dibaca.
  static const String body = 'PlusJakartaSans';

  /// Font piksel kini hanya dipakai untuk aksen merek tertentu.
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

  /// Padding horizontal layar.
  static const double screen = 20;

  /// Padding standar daftar halaman (bawah memberi ruang untuk navigasi).
  static const EdgeInsets page = EdgeInsets.fromLTRB(screen, 16, screen, 32);
}

/// Skala tipografi (sp): display 28–32, judul layar 24, seksi 18,
/// judul kartu 15–16, isi 14, pendukung 12.5, meta 11.5.
class AppText {
  AppText._();

  /// Angka/nilai menonjol (metrik, countdown, nominal).
  static TextStyle pixel({
    double size = 18,
    Color color = AppColors.ink,
    double letterSpacing = 0,
    double height = 1.15,
  }) {
    return TextStyle(
      fontFamily: AppFonts.body,
      fontSize: size,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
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
    double height = 1.25,
  }) {
    return TextStyle(
      fontFamily: AppFonts.body,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: size >= 20 ? -0.3 : -0.1,
      height: height,
      color: color,
    );
  }

  /// Label kecil / metadata.
  static TextStyle mono({
    double size = 11,
    Color color = AppColors.muted,
    FontWeight weight = FontWeight.w500,
    double letterSpacing = 0,
  }) {
    return TextStyle(
      fontFamily: AppFonts.body,
      fontSize: size < 11.5 ? 11.5 : size + 0.5,
      fontWeight: weight,
      letterSpacing: 0,
      height: 1.35,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static const TextStyle title = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 15.5,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
    height: 1.3,
    letterSpacing: -0.1,
  );

  static const TextStyle body = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 14,
    color: AppColors.ink,
    height: 1.45,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 12.5,
    color: AppColors.muted,
    height: 1.4,
  );
}

/// Jenis permukaan clay: dipilih sesuai fungsi, bukan dekorasi.
enum ClaySurface {
  /// Permukaan datar: daftar padat, keuangan, timeline, chat, formulir.
  flat,

  /// Permukaan terangkat: elemen kunci yang bisa disentuh.
  raised,

  /// Permukaan tertanam: sumur kontrol terpilih / kontrol tertekan.
  inset,
}

class AppTheme {
  AppTheme._();

  // ---- Radius ----
  static const double radiusSmall = 10;
  static const double radiusControl = 14;
  static const double radiusIcon = 14;
  static const double radiusCard = 20;
  static const double radiusHero = 24;
  static const double radiusChip = 8;

  // Dipertahankan untuk kompatibilitas.
  static const double shadowOffset = 4;
  static const double borderWidth = 1;

  static const BorderSide inkBorder =
      BorderSide(color: AppColors.line, width: borderWidth);

  /// Bayangan clay terangkat: bayangan lembut kanan-bawah + sorotan
  /// kiri-atas. [color] memberi rona bayangan (default navy).
  static List<BoxShadow> softShadow([Color color = AppColors.navy]) => [
        BoxShadow(
          color: color.withValues(alpha: color == AppColors.navy ? 0.09 : 0.16),
          blurRadius: 18,
          offset: const Offset(4, 8),
        ),
        const BoxShadow(
          color: Color(0xE6FFFFFF),
          blurRadius: 10,
          offset: Offset(-3, -3),
        ),
      ];

  /// Bayangan sangat tipis untuk permukaan datar.
  static const List<BoxShadow> flatShadow = [
    BoxShadow(
      color: Color(0x0A172B4D),
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
  ];

  /// Dekorasi sumur tertanam (inset clay).
  static BoxDecoration insetDecoration({double radius = radiusControl}) =>
      BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE1E5EC), Color(0xFFEDF0F5)],
        ),
        border: Border.all(color: const Color(0x99FFFFFF)),
      );

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: AppColors.white,
      secondary: AppColors.navy,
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
      // Ikon bawaan (kembali/tutup/menu) memakai set ikon Iconsax.
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(Iconsax.arrow_left_2_copy, size: 22),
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
        fillColor: AppColors.white,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        labelStyle: AppText.caption.copyWith(fontSize: 13.5),
        floatingLabelStyle: AppText.caption.copyWith(
            fontSize: 13.5, color: AppColors.primary, fontWeight: FontWeight.w600),
        hintStyle: AppText.caption.copyWith(fontSize: 13.5, color: AppColors.subtle),
        errorStyle: AppText.caption.copyWith(color: AppColors.danger),
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
        border: inputBorder(AppColors.line, 1),
        enabledBorder: inputBorder(AppColors.line, 1),
        focusedBorder: inputBorder(AppColors.primary, 1.6),
        errorBorder: inputBorder(AppColors.danger, 1),
        focusedErrorBorder: inputBorder(AppColors.danger, 1.6),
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
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusHero)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.navy,
        behavior: SnackBarBehavior.floating,
        shape: rounded(radiusControl),
        contentTextStyle: const TextStyle(
          fontFamily: AppFonts.body,
          color: AppColors.white,
          fontSize: 13.5,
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
        shape: rounded(16),
        elevation: 6,
        shadowColor: AppColors.navy.withValues(alpha: 0.15),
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
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.navy,
          foregroundColor: AppColors.white,
          elevation: 0,
          shape: rounded(radiusControl),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          side: inkBorder,
          shape: rounded(radiusControl),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }
}
