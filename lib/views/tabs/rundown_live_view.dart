import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/user_project_model.dart';

class RundownLiveView extends StatefulWidget {
  final AuthProjectController controller;
  final ProjectModel project;

  const RundownLiveView({
    super.key,
    required this.controller,
    required this.project,
  });

  @override
  State<RundownLiveView> createState() => _RundownLiveViewState();
}

class _RundownLiveViewState extends State<RundownLiveView> {
  bool _showCoreCrewNotes = false;

  @override
  Widget build(BuildContext context) {
    final canControl = widget.controller.effectiveRole.canControlLiveRundown;

    const sampleSessions = [
      (
        time: '08:00 - 08:30',
        title: 'Registrasi Peserta & Cek Perlengkapan',
        publicNote: 'Pintu aula dibuka untuk peserta.',
        crewNote: 'PIC: Acara & Keamanan • Proyektor dan mic siap H-30 menit.',
        readiness: 'Siap',
      ),
      (
        time: '08:30 - 09:00',
        title: 'Pembukaan & Sambutan Ketua Pelaksana',
        publicNote: 'Menyanyikan Indonesia Raya dan sambutan.',
        crewNote: 'Ketua Pelaksana wajib hadir di panggung • Operator slide aktif.',
        readiness: 'Menunggu Konfirmasi Audio',
      ),
      (
        time: '09:00 - 11:00',
        title: 'Sesi Materi Utama & Tanya Jawab',
        publicNote: 'Pemaparan materi oleh narasumber.',
        crewNote: 'Pubdok mengambil dokumentasi sesi • Medis standby di pos.',
        readiness: 'Siap',
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.cardBackground,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Event Delta (F1 Timing)',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '00:00 (Sesuai Rencana)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                canControl ? 'Kendali Koorlap/Ketua' : 'Mode Pantau',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            ChoiceChip(
              label: const Text('Rundown Umum'),
              selected: !_showCoreCrewNotes,
              onSelected: (_) => setState(() => _showCoreCrewNotes = false),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Panitia Inti'),
              selected: _showCoreCrewNotes,
              onSelected: (_) => setState(() => _showCoreCrewNotes = true),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...sampleSessions.map(
          (session) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.cardBackground,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      session.time,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    Text(
                      session.readiness,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  session.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _showCoreCrewNotes ? session.crewNote : session.publicNote,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}