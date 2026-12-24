import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Layanan notifikasi lokal perangkat (Android/iOS) agar pemberitahuan AIEM
/// benar-benar muncul di status bar & heads-up notification HP pengguna.
class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  int _nextId = 100;

  static const _channelAlerts = AndroidNotificationChannel(
    'aiem_alerts',
    'Pemberitahuan AIEM',
    description: 'Pesan panitia, rundown, dan pengingat tugas AIEM.',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  static const _channelEmergency = AndroidNotificationChannel(
    'aiem_emergency',
    'Siaran Darurat AIEM',
    description: 'Peringatan darurat penting dari panitia lapangan.',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  bool get _isSupportedMobile =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> initialize() async {
    if (_initialized || !_isSupportedMobile) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );
      await _plugin.initialize(settings);

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(_channelAlerts);
        await androidPlugin.createNotificationChannel(_channelEmergency);
        await androidPlugin.requestNotificationsPermission();
      }
      _initialized = true;
    } catch (_) {
      // Aman diabaikan pada lingkungan unit/widget test tanpa plugin native.
    }
  }

  /// Tampilkan notifikasi asli di HP pengguna (heads-up banner + status bar).
  Future<bool> show({
    required String title,
    required String body,
    bool isEmergency = false,
  }) async {
    if (!_isSupportedMobile) return false;
    if (!_initialized) {
      await initialize();
    }
    if (!_initialized) return false;
    try {
      final channel = isEmergency ? _channelEmergency : _channelAlerts;
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: Importance.max,
          priority: isEmergency ? Priority.max : Priority.high,
          playSound: true,
          enableVibration: true,
          ticker: title,
          styleInformation: BigTextStyleInformation(body),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );
      await _plugin.show(_nextId++, title, body, details);
      return true;
    } catch (_) {
      return false;
    }
  }
}
