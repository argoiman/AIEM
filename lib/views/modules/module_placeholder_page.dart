import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/module_style.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';

/// Halaman sementara untuk modul yang dibangun pada tahap berikutnya
/// (Blueprint 2D, Logistik & Inventaris, Medis/P3K, Keamanan & Darurat).
class ModulePlaceholderPage extends StatelessWidget {
  final CapabilityModule module;

  const ModulePlaceholderPage({super.key, required this.module});

  List<String> get _plannedFeatures {
    switch (module) {
      case CapabilityModule.blueprint2d:
        return [
          'Denah 2D venue dengan zona & titik penting',
          'Penanda posisi panggung, registrasi, pos medis, dan jalur evakuasi',
          'Catatan per zona untuk Logistik dan Keamanan',
        ];
      case CapabilityModule.logisticsInventory:
        return [
          'Daftar inventaris & peminjaman barang',
          'Checklist loading-in / loading-out',
          'Usulan kebutuhan barang terhubung ke RAB',
        ];
      case CapabilityModule.medicalP3k:
        return [
          'Stok P3K dan obat dasar',
          'Log penanganan peserta (akses terbatas)',
          'Pos medis & kontak rujukan',
        ];
      case CapabilityModule.securityEmergency:
        return [
          'Catatan pelanggaran (hanya Keamanan, Ketua, Koorlap)',
          'Prosedur evakuasi & kontak darurat',
          'Terhubung ke Siaran Darurat di Chat Hub',
        ];
      default:
        return ['Fitur modul ini sedang disiapkan.'];
    }
  }

  @override
  Widget build(BuildContext context) {
    return PixelPageScaffold(
      kicker: 'Modul divisi',
      title: module.label,
      accent: module.color,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          PixelCard(
            shadowColor: module.color,
            child: Column(
              children: [
                PixelIconBox(
                  icon: module.icon,
                  color: module.color,
                  size: 56,
                  iconColor:
                      module.color == AppColors.yellow ? AppColors.ink : AppColors.white,
                ),
                const SizedBox(height: 12),
                Text(module.label.toUpperCase(),
                    textAlign: TextAlign.center, style: AppText.pixel(size: 16)),
                const SizedBox(height: 6),
                const PixelTag(label: 'Segera hadir', color: AppColors.yellow, filled: true),
                const SizedBox(height: 10),
                Text(
                  'Modul ini sudah aktif untuk divisi Anda. Tampilan lengkapnya dibangun '
                  'pada tahap integrasi berikutnya.',
                  textAlign: TextAlign.center,
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          MonoKicker('Rencana fitur'),
          const SizedBox(height: 8),
          ..._plannedFeatures.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(width: 7, height: 7, color: module.color),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(f, style: AppText.body)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
