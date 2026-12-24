import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/views/modules/profile_page.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Panel Administrator AIEM:
/// - Ringkasan statistik sistem
/// - Kelola seluruh akun pengguna (buat, edit, aktif/nonaktif, reset sandi)
/// - Kelola seluruh proyek & ubah peran (role) serta divisi pengguna di tiap proyek
class AdminPanelPage extends StatefulWidget {
  final bool isRootHome;

  const AdminPanelPage({super.key, this.isRootHome = false});

  @override
  State<AdminPanelPage> createState() => _AdminPanelPageState();
}

class _AdminPanelPageState extends State<AdminPanelPage> {
  int _tab = 0; // 0 = Ringkasan, 1 = Pengguna, 2 = Proyek & Role
  bool _loading = true;
  String? _error;
  String _searchUser = '';

  Map<String, dynamic> _overview = const {};
  List<Map<String, dynamic>> _users = const [];
  List<Map<String, dynamic>> _projects = const [];

  static const _roleChoices = [
    ('project_leader', 'Ketua Pelaksana'),
    ('field_coordinator', 'Koordinator Lapangan'),
    ('division_coordinator', 'Koordinator Divisi'),
    ('division_member', 'Anggota Divisi'),
  ];

  static String _roleLabel(String raw) {
    for (final r in _roleChoices) {
      if (r.$1 == raw) return r.$2;
    }
    return raw;
  }

  static Color _roleColor(String raw) {
    switch (raw) {
      case 'project_leader':
        return AppColors.primary;
      case 'field_coordinator':
        return AppColors.warning;
      case 'division_coordinator':
        return AppColors.teal;
      default:
        return AppColors.muted;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAll());
  }

  Future<void> _loadAll() async {
    final c = AiemScope.of(context);
    final api = c.auth.apiClient;
    if (api == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final token = await c.auth.getAccessToken();
      if (token == null || token.isEmpty) {
        throw Exception('Sesi login tidak ditemukan.');
      }
      final results = await Future.wait([
        api.get('/admin/overview', accessToken: token),
        api.get('/admin/users', accessToken: token),
        api.get('/admin/projects', accessToken: token),
      ]);
      if (!mounted) return;
      setState(() {
        _overview = (results[0] is Map<String, dynamic>)
            ? results[0] as Map<String, dynamic>
            : const {};
        _users = (results[1] is List)
            ? (results[1] as List).whereType<Map<String, dynamic>>().toList()
            : const [];
        _projects = (results[2] is List)
            ? (results[2] as List).whereType<Map<String, dynamic>>().toList()
            : const [];
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showCreateUserSheet(AiemControllers c) async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final userCtrl = TextEditingController();
    final passCtrl = TextEditingController(text: 'aiem2026');
    bool saving = false;

    await showPixelSheet<void>(
      context,
      kicker: 'Administrator',
      title: 'Tambah Akun Pengguna Baru',
      color: AppColors.primary,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setSheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nama Lengkap *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: userCtrl,
              decoration: const InputDecoration(
                labelText: 'Username (opsional)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: passCtrl,
              decoration: const InputDecoration(
                labelText: 'Kata Sandi Awal * (min 6 karakter)',
              ),
            ),
            const SizedBox(height: 16),
            PixelButton(
              label: saving ? 'Menyimpan...' : 'Buat Akun',
              icon: Iconsax.user_add_copy,
              expand: true,
              onPressed: saving
                  ? null
                  : () async {
                      if (nameCtrl.text.trim().length < 2 ||
                          !emailCtrl.text.contains('@') ||
                          passCtrl.text.length < 6) {
                        showPixelSnack(
                          context,
                          'Isi nama, email valid, dan sandi minimal 6 karakter.',
                        );
                        return;
                      }
                      setSheet(() => saving = true);
                      try {
                        final token = await c.auth.getAccessToken();
                        await c.auth.apiClient!.post(
                          '/admin/users',
                          accessToken: token,
                          body: {
                            'full_name': nameCtrl.text.trim(),
                            'email': emailCtrl.text.trim(),
                            if (userCtrl.text.trim().isNotEmpty)
                              'username': userCtrl.text.trim(),
                            'password': passCtrl.text,
                          },
                        );
                        if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                        await _loadAll();
                        if (mounted) {
                          showPixelSnack(
                            this.context,
                            'Akun pengguna berhasil dibuat!',
                            mascot: MascotPose.merayakan,
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          showPixelSnack(
                            this.context,
                            e.toString().replaceFirst('Exception: ', ''),
                            mascot: MascotPose.sedih,
                          );
                        }
                      } finally {
                        if (sheetCtx.mounted) setSheet(() => saving = false);
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleUserActive(
    AiemControllers c,
    Map<String, dynamic> u,
  ) async {
    final nextActive = !(u['is_active'] == true);
    try {
      final token = await c.auth.getAccessToken();
      await c.auth.apiClient!.patch(
        '/admin/users/${u['id']}',
        accessToken: token,
        body: {'is_active': nextActive},
      );
      await _loadAll();
      if (!mounted) return;
      showPixelSnack(
        context,
        nextActive
            ? 'Akun ${u['full_name']} diaktifkan.'
            : 'Akun ${u['full_name']} dinonaktifkan.',
      );
    } catch (e) {
      if (!mounted) return;
      showPixelSnack(
        context,
        e.toString().replaceFirst('Exception: ', ''),
        mascot: MascotPose.sedih,
      );
    }
  }

  Future<void> _resetUserPassword(
    AiemControllers c,
    Map<String, dynamic> u,
  ) async {
    final newPass = await showPixelInputDialog(
      context,
      title: 'Reset Kata Sandi',
      label: 'Kata sandi baru (min 6 karakter)',
      confirmLabel: 'Simpan Sandi',
      description: 'Atur ulang kata sandi untuk ${u['full_name']} (${u['email']}).',
    );
    if (newPass == null || newPass.trim().length < 6) return;
    try {
      final token = await c.auth.getAccessToken();
      await c.auth.apiClient!.patch(
        '/admin/users/${u['id']}',
        accessToken: token,
        body: {'new_password': newPass.trim()},
      );
      if (!mounted) return;
      showPixelSnack(
        context,
        'Kata sandi ${u['full_name']} berhasil diperbarui!',
        mascot: MascotPose.merayakan,
      );
    } catch (e) {
      if (!mounted) return;
      showPixelSnack(
        context,
        e.toString().replaceFirst('Exception: ', ''),
        mascot: MascotPose.sedih,
      );
    }
  }

  Future<void> _showEditRoleSheet(
    AiemControllers c,
    Map<String, dynamic> project,
    Map<String, dynamic> member,
  ) async {
    String selectedRole = member['role']?.toString() ?? 'division_member';
    String? selectedDivId = member['division_id']?.toString();
    final divisions = (project['divisions'] is List)
        ? (project['divisions'] as List).whereType<Map<String, dynamic>>().toList()
        : const <Map<String, dynamic>>[];
    bool saving = false;

    await showPixelSheet<void>(
      context,
      kicker: project['name']?.toString() ?? 'Proyek',
      title: 'Ubah Peran & Divisi',
      color: AppColors.primary,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setSheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${member['full_name']} (${member['email']})',
              style: AppText.title,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: selectedRole,
              decoration: const InputDecoration(labelText: 'Peran (Role) *'),
              items: _roleChoices
                  .map(
                    (r) => DropdownMenuItem(value: r.$1, child: Text(r.$2)),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setSheet(() => selectedRole = v);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: divisions.any((d) => d['id'] == selectedDivId)
                  ? selectedDivId
                  : null,
              decoration: const InputDecoration(labelText: 'Divisi'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Semua Divisi / Tanpa Divisi Khusus'),
                ),
                ...divisions.map(
                  (d) => DropdownMenuItem<String?>(
                    value: d['id']?.toString(),
                    child: Text(d['name']?.toString() ?? 'Divisi'),
                  ),
                ),
              ],
              onChanged: (v) => setSheet(() => selectedDivId = v),
            ),
            const SizedBox(height: 16),
            PixelButton(
              label: saving ? 'Menyimpan...' : 'Simpan Perubahan Role',
              icon: Iconsax.tick_circle_copy,
              variant: PixelButtonVariant.success,
              expand: true,
              onPressed: saving
                  ? null
                  : () async {
                      setSheet(() => saving = true);
                      try {
                        final token = await c.auth.getAccessToken();
                        await c.auth.apiClient!.patch(
                          '/admin/projects/${project['id']}/members/${member['membership_id']}/role',
                          accessToken: token,
                          body: {
                            'role': selectedRole,
                            'division_id': selectedDivId,
                          },
                        );
                        if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                        await _loadAll();
                        if (mounted) {
                          showPixelSnack(
                            this.context,
                            'Peran ${member['full_name']} diubah menjadi ${_roleLabel(selectedRole)}!',
                            mascot: MascotPose.merayakan,
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          showPixelSnack(
                            this.context,
                            e.toString().replaceFirst('Exception: ', ''),
                            mascot: MascotPose.sedih,
                          );
                        }
                      } finally {
                        if (sheetCtx.mounted) setSheet(() => saving = false);
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddMemberSheet(
    AiemControllers c,
    Map<String, dynamic> project,
  ) async {
    if (_users.isEmpty) return;
    String selectedUserId = _users.first['id'].toString();
    String selectedRole = 'division_member';
    final divisions = (project['divisions'] is List)
        ? (project['divisions'] as List).whereType<Map<String, dynamic>>().toList()
        : const <Map<String, dynamic>>[];
    String? selectedDivId =
        divisions.isNotEmpty ? divisions.first['id']?.toString() : null;
    bool saving = false;

    await showPixelSheet<void>(
      context,
      kicker: project['name']?.toString() ?? 'Proyek',
      title: 'Tambah / Atur Anggota Proyek',
      color: AppColors.primary,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setSheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: selectedUserId,
              decoration: const InputDecoration(labelText: 'Pilih Pengguna *'),
              items: _users
                  .map(
                    (u) => DropdownMenuItem(
                      value: u['id'].toString(),
                      child: Text('${u['full_name']} (${u['email']})'),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setSheet(() => selectedUserId = v);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: selectedRole,
              decoration: const InputDecoration(labelText: 'Peran (Role) *'),
              items: _roleChoices
                  .map(
                    (r) => DropdownMenuItem(value: r.$1, child: Text(r.$2)),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setSheet(() => selectedRole = v);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: selectedDivId,
              decoration: const InputDecoration(labelText: 'Divisi'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Semua Divisi'),
                ),
                ...divisions.map(
                  (d) => DropdownMenuItem<String?>(
                    value: d['id']?.toString(),
                    child: Text(d['name']?.toString() ?? 'Divisi'),
                  ),
                ),
              ],
              onChanged: (v) => setSheet(() => selectedDivId = v),
            ),
            const SizedBox(height: 16),
            PixelButton(
              label: saving ? 'Menyimpan...' : 'Tambahkan ke Proyek',
              icon: Iconsax.user_add_copy,
              expand: true,
              onPressed: saving
                  ? null
                  : () async {
                      setSheet(() => saving = true);
                      try {
                        final token = await c.auth.getAccessToken();
                        await c.auth.apiClient!.post(
                          '/admin/projects/${project['id']}/members',
                          accessToken: token,
                          body: {
                            'user_id': selectedUserId,
                            'role': selectedRole,
                            'division_id': selectedDivId,
                          },
                        );
                        if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                        await _loadAll();
                        if (mounted) {
                          showPixelSnack(
                            this.context,
                            'Anggota & peran proyek berhasil disimpan!',
                            mascot: MascotPose.merayakan,
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          showPixelSnack(
                            this.context,
                            e.toString().replaceFirst('Exception: ', ''),
                            mascot: MascotPose.sedih,
                          );
                        }
                      } finally {
                        if (sheetCtx.mounted) setSheet(() => saving = false);
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleProjectStatus(
    AiemControllers c,
    Map<String, dynamic> proj,
  ) async {
    final nextStatus = proj['status'] == 'active' ? 'archived' : 'active';
    try {
      final token = await c.auth.getAccessToken();
      await c.auth.apiClient!.patch(
        '/admin/projects/${proj['id']}',
        accessToken: token,
        body: {'status': nextStatus},
      );
      await _loadAll();
      if (!mounted) return;
      showPixelSnack(
        context,
        nextStatus == 'active'
            ? 'Proyek "${proj['name']}" diaktifkan.'
            : 'Proyek "${proj['name']}" diarsipkan.',
      );
    } catch (e) {
      if (!mounted) return;
      showPixelSnack(
        context,
        e.toString().replaceFirst('Exception: ', ''),
        mascot: MascotPose.sedih,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, c) {
        return PixelPageScaffold(
          kicker: 'Administrator AIEM',
          title: 'Panel Admin',
          accent: AppColors.primary,
          actions: [
            PixelIconButton(
              tooltip: 'Muat ulang data',
              icon: Iconsax.refresh_copy,
              onPressed: _loading ? null : _loadAll,
            ),
            if (widget.isRootHome) ...[
              const SizedBox(width: 8),
              PixelIconButton(
                tooltip: 'Profil & Tampilan',
                icon: Iconsax.user_edit_copy,
                onPressed: () =>
                    pushAiemPage(context, (_) => const ProfilePage()),
              ),
              const SizedBox(width: 8),
              PixelIconButton(
                tooltip: 'Keluar Akun',
                icon: Iconsax.logout_copy,
                onPressed: c.auth.logout,
              ),
            ],
            const SizedBox(width: 12),
          ],
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
            children: [
              // Hero Banner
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
                        child: CardWaveAccent(height: 76),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  MonoKicker(
                                    'Akses Penuh Sistem',
                                    color: Color(0xFFDCE8FF),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Kontrol Pusat AIEM',
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Kelola seluruh akun pengguna, proyek acara, serta ubah peran & divisi secara langsung.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFFE6EEFF),
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            const AiemMascotFloating(
                              pose: MascotPose.membawaMap,
                              height: 72,
                              floatDistance: 2.0,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              PixelSegmented<int>(
                selected: _tab,
                onChanged: (v) => setState(() => _tab = v),
                options: const [
                  (0, 'Ringkasan'),
                  (1, 'Pengguna'),
                  (2, 'Proyek & Role'),
                ],
              ),
              const SizedBox(height: 14),

              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                MascotErrorBanner(message: _error!)
              else if (_tab == 0)
                _buildOverviewTab(c)
              else if (_tab == 1)
                _buildUsersTab(c)
              else
                _buildProjectsTab(c),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOverviewTab(AiemControllers c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: PixelStat(
                value:
                    '${_overview['active_users'] ?? 0}/${_overview['total_users'] ?? 0}',
                label: 'Pengguna Aktif',
                icon: Iconsax.people_copy,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PixelStat(
                value:
                    '${_overview['active_projects'] ?? 0}/${_overview['total_projects'] ?? 0}',
                label: 'Proyek Aktif',
                icon: Iconsax.folder_open_copy,
                color: AppColors.teal,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: PixelStat(
                value: '${_overview['total_divisions'] ?? 0}',
                label: 'Total Divisi',
                icon: Iconsax.briefcase_copy,
                color: AppColors.warning,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PixelStat(
                value: '${_overview['total_tasks'] ?? 0}',
                label: 'Total Tugas',
                icon: Iconsax.task_square_copy,
                color: AppColors.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: PixelStat(
                value: '${_overview['total_documents'] ?? 0}',
                label: 'Dokumen Brankas',
                icon: Iconsax.document_copy,
                color: AppColors.royalBlue,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PixelStat(
                value: '${_overview['total_ai_jobs'] ?? 0}',
                label: 'Aktivitas AI',
                icon: Iconsax.magicpen_copy,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        PixelButton(
          label: 'Tambah Akun Pengguna Baru',
          icon: Iconsax.user_add_copy,
          expand: true,
          onPressed: () => _showCreateUserSheet(c),
        ),
        const SizedBox(height: 10),
        PixelButton(
          label: 'Kelola Proyek & Ubah Role Anggota',
          icon: Iconsax.setting_2_copy,
          variant: PixelButtonVariant.secondary,
          expand: true,
          onPressed: () => setState(() => _tab = 2),
        ),
      ],
    );
  }

  Widget _buildUsersTab(AiemControllers c) {
    final q = _searchUser.trim().toLowerCase();
    final filtered = _users.where((u) {
      if (q.isEmpty) return true;
      return (u['full_name']?.toString().toLowerCase().contains(q) ?? false) ||
          (u['email']?.toString().toLowerCase().contains(q) ?? false);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Cari nama atau email...',
                  prefixIcon: Icon(Iconsax.search_normal_copy, size: 18),
                ),
                onChanged: (v) => setState(() => _searchUser = v),
              ),
            ),
            const SizedBox(width: 8),
            PixelButton(
              label: 'Baru',
              icon: Iconsax.user_add_copy,
              compact: true,
              onPressed: () => _showCreateUserSheet(c),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...filtered.map((u) {
          final isActive = u['is_active'] == true;
          final isAdmin = u['is_super_admin'] == true;
          final memberships = (u['memberships'] is List)
              ? (u['memberships'] as List).whereType<Map<String, dynamic>>().toList()
              : const <Map<String, dynamic>>[];

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PixelCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PixelAvatar(
                        initials: PixelAvatar.initialsOf(
                          u['full_name']?.toString() ?? 'U',
                        ),
                        color: PixelAvatar.colorFor(u['id']?.toString() ?? ''),
                        size: 40,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              u['full_name']?.toString() ?? '-',
                              style: AppText.title,
                            ),
                            Text(
                              '${u['email']} • @${u['username'] ?? '-'}',
                              style: AppText.caption,
                            ),
                          ],
                        ),
                      ),
                      PixelTag(
                        label: isAdmin
                            ? 'Admin'
                            : (isActive ? 'Aktif' : 'Nonaktif'),
                        color: isAdmin
                            ? AppColors.primary
                            : (isActive ? AppColors.success : AppColors.danger),
                      ),
                    ],
                  ),
                  if (memberships.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: memberships.map((m) {
                        return PixelTag(
                          label:
                              '${m['project_name']}: ${_roleLabel(m['role']?.toString() ?? '')}',
                          color: _roleColor(m['role']?.toString() ?? ''),
                        );
                      }).toList(),
                    ),
                  ],
                  if (!isAdmin) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        PixelButton(
                          label: isActive ? 'Nonaktifkan' : 'Aktifkan',
                          compact: true,
                          variant: isActive
                              ? PixelButtonVariant.warning
                              : PixelButtonVariant.success,
                          onPressed: () => _toggleUserActive(c, u),
                        ),
                        PixelButton(
                          label: 'Reset Sandi',
                          icon: Iconsax.key_copy,
                          compact: true,
                          variant: PixelButtonVariant.secondary,
                          onPressed: () => _resetUserPassword(c, u),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildProjectsTab(AiemControllers c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _projects.map((proj) {
        final isActive = proj['status'] == 'active';
        final members = (proj['members'] is List)
            ? (proj['members'] as List).whereType<Map<String, dynamic>>().toList()
            : const <Map<String, dynamic>>[];

        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: PixelCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            proj['name']?.toString() ?? 'Proyek',
                            style: AppText.title,
                          ),
                          Text(
                            '${proj['location_text'] ?? '-'} • ${members.length} anggota',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    PixelTag(
                      label: isActive ? 'Aktif' : 'Arsip',
                      color: isActive ? AppColors.success : AppColors.muted,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    PixelButton(
                      label: 'Masuk Proyek',
                      icon: Iconsax.login_copy,
                      compact: true,
                      variant: PixelButtonVariant.success,
                      onPressed: () {
                        final pid = proj['id']?.toString();
                        if (pid != null) {
                          c.auth.selectProject(pid);
                          if (!widget.isRootHome && Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          }
                        }
                      },
                    ),
                    PixelButton(
                      label: '+ Anggota',
                      icon: Iconsax.user_add_copy,
                      compact: true,
                      onPressed: () => _showAddMemberSheet(c, proj),
                    ),
                    PixelButton(
                      label: isActive ? 'Arsipkan' : 'Aktifkan',
                      compact: true,
                      variant: PixelButtonVariant.secondary,
                      onPressed: () => _toggleProjectStatus(c, proj),
                    ),
                  ],
                ),
                if (members.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const DashedDivider(),
                  const SizedBox(height: 10),
                  ...members.map((m) {
                    final roleStr = m['role']?.toString() ?? 'division_member';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m['full_name']?.toString() ?? '-',
                                  style: AppText.title.copyWith(fontSize: 14.5),
                                ),
                                const SizedBox(height: 2),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    PixelTag(
                                      label: _roleLabel(roleStr),
                                      color: _roleColor(roleStr),
                                    ),
                                    PixelTag(
                                      label: m['division_name']?.toString() ??
                                          'Semua Divisi',
                                      color: AppColors.muted,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          PixelButton(
                            label: 'Ubah Role',
                            compact: true,
                            variant: PixelButtonVariant.secondary,
                            onPressed: () => _showEditRoleSheet(c, proj, m),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
