import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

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

  /// Abu-abu sangat muda untuk latar kontrol (segmented, tombol ikon).
  static const Color surfaceMuted = Color(0xFFF1F5F9);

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

  /// Font piksel kini hanya dipakai untuk aksen merek tertentu.
  static const String pixel = 'Silkscreen';
  static const String mono = 'SpaceMono';
  static const List<String> monoFallback = ['monospace'];
}

/// Gaya teks AIEM: seluruhnya Poppins dengan hierarki yang bersih
/// (gaya dasbor modern — angka tebal, label kecil abu-abu).
class AppText {
  AppText._();

  /// Angka/nilai menonjol (dulu font piksel): Poppins tebal.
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
      letterSpacing: 0,
      height: height,
      color: color,
    );
  }

  /// Judul & sub-judul.
  static TextStyle heading({
    double size = 20,
    Color color = AppColors.ink,
    FontWeight weight = FontWeight.w600,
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

  /// Label kecil/meta (dulu font mono): Poppins kecil abu-abu.
  static TextStyle mono({
    double size = 11,
    Color color = AppColors.muted,
    FontWeight weight = FontWeight.w400,
    double letterSpacing = 0,
  }) {
    return TextStyle(
      fontFamily: AppFonts.body,
      fontSize: size + 0.5,
      fontWeight: weight,
      letterSpacing: 0,
      height: 1.35,
      color: color,
    );
  }

  static const TextStyle title = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
    height: 1.3,
  );

  static const TextStyle body = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 13.5,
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

  /// Radius standar komponen.
  static const double radiusCard = 20;
  static const double radiusControl = 14;
  static const double radiusChip = 8;

  // Dipertahankan untuk kompatibilitas; kini garis tipis lembut.
  static const double shadowOffset = 4;
  static const double borderWidth = 1;

  static const BorderSide inkBorder =
      BorderSide(color: AppColors.line, width: borderWidth);

  /// Bayangan lembut khas kartu.
  static List<BoxShadow> softShadow([Color color = AppColors.ink]) => [
        BoxShadow(
          color: color.withValues(alpha: color == AppColors.ink ? 0.06 : 0.22),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ];

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: AppColors.white,
      secondary: AppColors.accent,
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
      splashFactory: InkSparkle.splashFactory,
      textTheme: const TextTheme(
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
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        labelStyle: AppText.caption.copyWith(fontSize: 13),
        floatingLabelStyle:
            AppText.caption.copyWith(fontSize: 13, color: AppColors.primary),
        hintStyle: AppText.caption.copyWith(fontSize: 13),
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
        shape: rounded(24),
        elevation: 0,
        titleTextStyle: AppText.heading(size: 18),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.white,
        modalBackgroundColor: AppColors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        behavior: SnackBarBehavior.floating,
        shape: rounded(14),
        contentTextStyle: const TextStyle(
          fontFamily: AppFonts.body,
          color: AppColors.white,
          fontSize: 13,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: rounded(6),
        side: const BorderSide(color: AppColors.line, width: 1.6),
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
        shadowColor: AppColors.ink.withValues(alpha: 0.15),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.white,
        shape: rounded(24),
        elevation: 0,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          shape: rounded(radiusControl),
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
