import 'dart:io' show File;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/modules/admin_panel_page.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Halaman Profil Pengguna:
/// - Edit Foto Profil (galeri lokal, tersimpan persisten)
/// - Mode Gelap / Terang / Ikuti Sistem (stabil & konsisten)
/// - Pengaturan Aksesibilitas (Ukuran Font, Teks Tebal, Kurangi Animasi)
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _pickingPhoto = false;

  Future<void> _pickProfilePhoto(AiemControllers c) async {
    if (_pickingPhoto) return;
    setState(() => _pickingPhoto = true);
    try {
      final picked = await FilePicker.pickFile(type: FileType.image);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      await c.prefs.setAvatarBytes(
        bytes,
        ext: picked.extension ?? 'jpg',
      );
      if (!mounted) return;
      showPixelSnack(
        context,
        'Foto profil berhasil diperbarui!',
        mascot: MascotPose.merayakan,
      );
    } catch (e) {
      if (!mounted) return;
      showPixelSnack(
        context,
        'Gagal memilih foto profil: $e',
        mascot: MascotPose.sedih,
      );
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, c) {
        final user = c.auth.currentUser;
        final project = c.auth.activeProject;
        final role = c.auth.effectiveRole;
        final prefs = c.prefs;
        final isDark = AppColors.darkMode;

        final name = user?.name ?? 'Panitia AIEM';
        final email = user?.email ?? '-';
        final username = user?.username ?? '';
        final avatarColor = PixelAvatar.colorFor(user?.id ?? name);

        return PixelPageScaffold(
          kicker: project?.name ?? 'Akun & Preferensi',
          title: 'Profil & Tampilan',
          accent: AppColors.primary,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 36),
            children: [
              // ---- Hero Profil + Foto ----
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusHero),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: AppColors.heroGradient,
                    boxShadow: AppColors.darkMode
                        ? null
                        : AppTheme.softShadow(AppColors.primary),
                  ),
                  child: Stack(
                    children: [
                      const Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: CardWaveAccent(height: 82),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                GestureDetector(
                                  onTap: () => _pickProfilePhoto(c),
                                  child: Container(
                                    width: 78,
                                    height: 78,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: avatarColor,
                                      border: Border.all(
                                        color: AppColors.white,
                                        width: 3,
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: prefs.hasAvatarFile
                                        ? Image.file(
                                            File(prefs.avatarPath!),
                                            fit: BoxFit.cover,
                                          )
                                        : Center(
                                            child: Text(
                                              PixelAvatar.initialsOf(name),
                                              style: const TextStyle(
                                                fontFamily: AppFonts.body,
                                                fontSize: 28,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: GestureDetector(
                                    onTap: () => _pickProfilePhoto(c),
                                    child: Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: AppColors.white,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppColors.primary,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: const Icon(
                                        Iconsax.camera_copy,
                                        size: 16,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontFamily: AppFonts.body,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    email,
                                    style: TextStyle(
                                      fontFamily: AppFonts.body,
                                      fontSize: 13.5,
                                      color: Colors.white.withValues(alpha: 0.88),
                                    ),
                                  ),
                                  if (username.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      '@$username',
                                      style: TextStyle(
                                        fontFamily: AppFonts.body,
                                        fontSize: 12.5,
                                        color:
                                            Colors.white.withValues(alpha: 0.76),
                                      ),
                                    ),
                                  ],
                                  if (project != null) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.18),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        role.label,
                                        style: const TextStyle(
                                          fontFamily: AppFonts.body,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Aksi Foto Profil
              Row(
                children: [
                  Expanded(
                    child: PixelButton(
                      label: _pickingPhoto
                          ? 'Memilih foto...'
                          : 'Ganti Foto Profil',
                      icon: Iconsax.gallery_edit_copy,
                      compact: true,
                      onPressed:
                          _pickingPhoto ? null : () => _pickProfilePhoto(c),
                    ),
                  ),
                  if (prefs.hasAvatarFile) ...[
                    const SizedBox(width: 8),
                    PixelButton(
                      label: 'Hapus Foto',
                      icon: Iconsax.trash_copy,
                      compact: true,
                      variant: PixelButtonVariant.secondary,
                      onPressed: () async {
                        await prefs.clearAvatar();
                        if (context.mounted) {
                          showPixelSnack(context, 'Foto profil dihapus.');
                        }
                      },
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 18),

              // ---- Mode Gelap / Terang ----
              PixelCard(
                surface: ClaySurface.raised,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isDark ? Iconsax.moon_copy : Iconsax.sun_1_copy,
                          size: 20,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text('Mode Tampilan', style: AppText.title),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pilih tema terang, gelap, atau ikuti sistem perangkat.',
                      style: AppText.caption,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _ThemeChoiceTile(
                            label: 'Terang',
                            icon: Iconsax.sun_1_copy,
                            selected: prefs.themeMode == ThemeMode.light,
                            previewBg: const Color(0xFFF6F8FF),
                            previewCard: Colors.white,
                            onTap: () => prefs.setThemeMode(ThemeMode.light),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ThemeChoiceTile(
                            label: 'Gelap',
                            icon: Iconsax.moon_copy,
                            selected: prefs.themeMode == ThemeMode.dark,
                            previewBg: const Color(0xFF0B1324),
                            previewCard: const Color(0xFF1A2947),
                            onTap: () => prefs.setThemeMode(ThemeMode.dark),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ThemeChoiceTile(
                            label: 'Sistem',
                            icon: Iconsax.mobile_copy,
                            selected: prefs.themeMode == ThemeMode.system,
                            previewBg: const Color(0xFF2257B6),
                            previewCard: const Color(0xFF3979E8),
                            onTap: () => prefs.setThemeMode(ThemeMode.system),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ---- Pengaturan Aksesibilitas & Font ----
              PixelCard(
                surface: ClaySurface.raised,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Iconsax.text_copy,
                          size: 20,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Aksesibilitas & Ukuran Teks',
                            style: AppText.title,
                          ),
                        ),
                        PixelTag(
                          label:
                              '${prefs.fontScaleLabel} (${(prefs.fontScale * 100).round()}%)',
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Atur ukuran huruf dan ketebalan teks agar lebih nyaman dibaca.',
                      style: AppText.caption,
                    ),
                    const SizedBox(height: 12),

                    // Pratinjau teks langsung
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.adaptiveSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.adaptiveLine),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pratinjau Tulisan AIEM',
                            style: AppText.title,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Rapat koordinasi dimulai pukul 09.00 WIB di Aula Gedung G.',
                            style: AppText.body,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final preset in const [
                          ('Kecil', 0.92),
                          ('Normal', 1.00),
                          ('Besar', 1.12),
                          ('Sangat Besar', 1.24),
                        ])
                          ChoiceChip(
                            label: Text(preset.$1),
                            selected: (prefs.fontScale - preset.$2).abs() < 0.03,
                            onSelected: (_) => prefs.setFontScale(preset.$2),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Slider(
                      value: prefs.fontScale.clamp(0.90, 1.30),
                      min: 0.90,
                      max: 1.30,
                      divisions: 8,
                      label: '${(prefs.fontScale * 100).round()}%',
                      onChanged: (v) => prefs.setFontScale(v),
                    ),
                    const DashedDivider(),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Teks Tebal (Kontras Tinggi)',
                          style: AppText.title.copyWith(fontSize: 15)),
                      subtitle: Text(
                        'Mempertebal huruf agar lebih mudah dibaca.',
                        style: AppText.caption,
                      ),
                      value: prefs.boldText,
                      onChanged: prefs.setBoldText,
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Kurangi Animasi',
                          style: AppText.title.copyWith(fontSize: 15)),
                      subtitle: Text(
                        'Meminimalkan efek gerak transisi layar.',
                        style: AppText.caption,
                      ),
                      value: prefs.reduceMotion,
                      onChanged: prefs.setReduceMotion,
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () async {
                          await prefs.resetAccessibility();
                          if (context.mounted) {
                            showPixelSnack(
                              context,
                              'Pengaturan aksesibilitas dikembalikan ke bawaan.',
                            );
                          }
                        },
                        icon: const Icon(Iconsax.refresh_copy, size: 16),
                        label: const Text('Reset ke Bawaan'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ---- Akun & Sesi ----
              PixelCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Akun & Sesi', style: AppText.title),
                    const SizedBox(height: 10),
                    if (c.auth.isSuperAdmin) ...[
                      PixelButton(
                        label: 'Buka Panel Admin',
                        icon: Iconsax.shield_tick_copy,
                        expand: true,
                        onPressed: () =>
                            pushAiemPage(context, (_) => const AdminPanelPage()),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (project != null) ...[
                      PixelButton(
                        label: 'Ganti Proyek Aktif',
                        icon: Iconsax.folder_open_copy,
                        variant: PixelButtonVariant.secondary,
                        expand: true,
                        onPressed: () {
                          Navigator.of(context).pop();
                          c.auth.clearActiveProject();
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                    PixelButton(
                      label: 'Keluar dari Akun',
                      icon: Iconsax.logout_copy,
                      variant: PixelButtonVariant.danger,
                      expand: true,
                      onPressed: () async {
                        final ok = await showPixelConfirm(
                          context,
                          title: 'Keluar dari AIEM?',
                          message: 'Sesi login Anda akan diakhiri di perangkat ini.',
                          confirmLabel: 'Keluar',
                          variant: PixelButtonVariant.danger,
                        );
                        if (!ok || !context.mounted) return;
                        Navigator.of(context).pop();
                        await c.auth.logout();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ThemeChoiceTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color previewBg;
  final Color previewCard;
  final VoidCallback onTap;

  const _ThemeChoiceTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.previewBg,
    required this.previewCard,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = selected ? AppColors.primary : AppColors.adaptiveLine;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: AppColors.darkMode ? 0.22 : 0.10)
              : AppColors.adaptiveSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: borderColor,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              height: 40,
              width: double.infinity,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: previewBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.black.withValues(alpha: 0.08),
                ),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 34,
                  height: 16,
                  decoration: BoxDecoration(
                    color: previewCard,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Icon(
              icon,
              size: 18,
              color: selected ? AppColors.primary : AppColors.adaptiveMuted,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: AppText.caption.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? AppColors.primary : AppColors.adaptiveInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
