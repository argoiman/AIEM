import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/comms_docs_model.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Modul Blueprint 2D untuk demonstrasi pengelolaan berkas denah.
class BlueprintPage extends StatefulWidget {
  const BlueprintPage({super.key});

  @override
  State<BlueprintPage> createState() => _BlueprintPageState();
}

class _BlueprintPageState extends State<BlueprintPage> {
  final List<String> _svgFiles = [];

  void _addSvg() {
    setState(() {
      _svgFiles.add('Denah Acara ${_svgFiles.length + 1}.svg');
    });
  }

  void _generateBlueprint(AiemControllers controllers, String projectName) {
    controllers.comms.uploadDocument(
      title: 'Blueprint $projectName.svg',
      category: DocumentCategory.blueprint,
      access: DocumentAccess.allCommittee,
      fileType: 'SVG',
    );
    showPixelSnack(context, 'Blueprint SVG demo tersimpan di Brankas Dokumen.');
  }

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, controllers) {
        final project = controllers.auth.activeProject!;
        return PixelPageScaffold(
          kicker: project.name,
          title: 'Blueprint 2D',
          accent: AppColors.secondary,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              PixelCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const MonoKicker('Stage & Management'),
                    const SizedBox(height: 6),
                    Text(
                      'Kelola denah panggung, booth, meja registrasi, jalur pengunjung, dll.',
                      style: AppText.body.copyWith(fontSize: 13, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              PixelButton(
                label: 'Unggah SVG',
                icon: Iconsax.document_upload_copy,
                expand: true,
                onPressed: _addSvg,
              ),
              const SizedBox(height: 10),
              if (_svgFiles.isEmpty)
                const EmptyStateBox(
                  icon: Iconsax.document_text_copy,
                  title: 'Belum ada SVG',
                  message: 'Tekan Unggah SVG untuk menambahkan berkas demo ke daftar.',
                )
              else
                ..._svgFiles.map(
                  (fileName) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: PixelCard(
                      shadow: 2,
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const PixelIconBox(
                            icon: Iconsax.document_text_copy,
                            color: AppColors.secondary,
                            size: 40,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  fileName,
                                  style: AppText.title.copyWith(fontSize: 13.5),
                                ),
                                Text(
                                  'SVG demo • belum membaca berkas asli',
                                  style: AppText.caption.copyWith(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const PixelTag(
                            label: 'sVG', // thanks a lot _sentenceCase -H
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              PixelButton(
                label: 'Generate Blueprint',
                icon: Iconsax.magic_star_copy,
                expand: true,
                variant: PixelButtonVariant.success,
                onPressed: () => _generateBlueprint(controllers, project.name),
              ),
              const SizedBox(height: 10),
              Text(
                'Mode demonstrasi: belum membuat atau memvalidasi isi SVG. '
                'AI Blueprint dan gateway model belum dikonfigurasi.',
                style: AppText.caption,
              ),
            ],
          ),
        );
      },
    );
  }
}
