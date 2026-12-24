
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:aiem/services/local_notification_service.dart';
import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AIEMApp());
  // Inisialisasi notifikasi & izin OS secara non-blocking agar layar langsung muncul instan
  unawaited(LocalNotificationService.instance.initialize());
}