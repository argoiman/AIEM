import 'dart:io' show Directory, File, Platform;

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:aiem/config/app_theme.dart';

/// Controller preferensi tampilan, aksesibilitas, dan foto profil pengguna.
/// Tersimpan persisten di perangkat (mode gelap/terang, ukuran font, teks tebal,
/// kurangi animasi, serta path foto profil).
class AppPreferencesController extends ChangeNotifier {
  final FlutterSecureStorage _storage;

  static const _kThemeMode = 'aiem_pref_theme_mode';
  static const _kFontScale = 'aiem_pref_font_scale';
  static const _kBoldText = 'aiem_pref_bold_text';
  static const _kReduceMotion = 'aiem_pref_reduce_motion';
  static const _kAvatarPath = 'aiem_pref_avatar_path';

  ThemeMode _themeMode = ThemeMode.light;
  double _fontScale = 1.0;
  bool _boldText = false;
  bool _reduceMotion = false;
  String? _avatarPath;

  AppPreferencesController({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  ThemeMode get themeMode => _themeMode;
  double get fontScale => _fontScale;
  bool get boldText => _boldText;
  bool get reduceMotion => _reduceMotion;
  String? get avatarPath => _avatarPath;

  bool get hasAvatarFile {
    final p = _avatarPath;
    if (p == null || p.isEmpty) return false;
    try {
      return File(p).existsSync();
    } catch (_) {
      return false;
    }
  }

  String get fontScaleLabel {
    if (_fontScale <= 0.95) return 'Kecil';
    if (_fontScale <= 1.08) return 'Normal';
    if (_fontScale <= 1.18) return 'Besar';
    return 'Sangat Besar';
  }

  Future<void> load() async {
    try {
      final rawTheme = await _storage.read(key: _kThemeMode);
      if (rawTheme == 'dark') {
        _themeMode = ThemeMode.dark;
      } else if (rawTheme == 'system') {
        _themeMode = ThemeMode.system;
      } else if (rawTheme == 'light') {
        _themeMode = ThemeMode.light;
      }

      final rawScale = await _storage.read(key: _kFontScale);
      final parsedScale = double.tryParse(rawScale ?? '');
      if (parsedScale != null && parsedScale >= 0.85 && parsedScale <= 1.35) {
        _fontScale = parsedScale;
      }

      final rawBold = await _storage.read(key: _kBoldText);
      if (rawBold != null) _boldText = rawBold == 'true';

      final rawMotion = await _storage.read(key: _kReduceMotion);
      if (rawMotion != null) _reduceMotion = rawMotion == 'true';

      final rawAvatar = await _storage.read(key: _kAvatarPath);
      if (rawAvatar != null && rawAvatar.isNotEmpty) {
        _avatarPath = rawAvatar;
      }
      _syncDarkFlag();
      notifyListeners();
    } catch (_) {
      // Abaikan di lingkungan test tanpa plugin native.
    }
  }

  void _syncDarkFlag() {
    final platformDark =
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    AppColors.darkMode = _themeMode == ThemeMode.dark ||
        (_themeMode == ThemeMode.system && platformDark);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    _syncDarkFlag();
    notifyListeners();
    try {
      await _storage.write(
        key: _kThemeMode,
        value: switch (mode) {
          ThemeMode.dark => 'dark',
          ThemeMode.system => 'system',
          ThemeMode.light => 'light',
        },
      );
    } catch (_) {}
  }

  Future<void> setFontScale(double scale) async {
    final clamped = scale.clamp(0.90, 1.30);
    if ((_fontScale - clamped).abs() < 0.005) return;
    _fontScale = clamped;
    notifyListeners();
    try {
      await _storage.write(
        key: _kFontScale,
        value: clamped.toStringAsFixed(2),
      );
    } catch (_) {}
  }

  Future<void> setBoldText(bool enabled) async {
    if (_boldText == enabled) return;
    _boldText = enabled;
    notifyListeners();
    try {
      await _storage.write(key: _kBoldText, value: enabled.toString());
    } catch (_) {}
  }

  Future<void> setReduceMotion(bool enabled) async {
    if (_reduceMotion == enabled) return;
    _reduceMotion = enabled;
    notifyListeners();
    try {
      await _storage.write(key: _kReduceMotion, value: enabled.toString());
    } catch (_) {}
  }

  /// Simpan foto profil yang dipilih ke penyimpanan lokal persisten.
  Future<void> setAvatarBytes(List<int> bytes, {String ext = 'jpg'}) async {
    final dir = Directory('${Directory.systemTemp.path}${Platform.pathSeparator}aiem_profile');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final cleanExt = ext.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final file = File(
      '${dir.path}${Platform.pathSeparator}avatar_${DateTime.now().millisecondsSinceEpoch}.${cleanExt.isEmpty ? "jpg" : cleanExt}',
    );
    await file.writeAsBytes(bytes, flush: true);
    _avatarPath = file.path;
    notifyListeners();
    try {
      await _storage.write(key: _kAvatarPath, value: file.path);
    } catch (_) {}
  }

  Future<void> clearAvatar() async {
    _avatarPath = null;
    notifyListeners();
    try {
      await _storage.delete(key: _kAvatarPath);
    } catch (_) {}
  }

  Future<void> resetAccessibility() async {
    _fontScale = 1.0;
    _boldText = false;
    _reduceMotion = false;
    notifyListeners();
    try {
      await _storage.write(key: _kFontScale, value: '1.00');
      await _storage.write(key: _kBoldText, value: 'false');
      await _storage.write(key: _kReduceMotion, value: 'false');
    } catch (_) {}
  }
}
