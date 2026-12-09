import 'package:flutter/foundation.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/comms_docs_model.dart';
import 'package:aiem/models/user_project_model.dart';

/// Controller Komunikasi Terpadu, Brankas Dokumen, dan Persuratan.
///
/// Integrasi berikutnya: tabel `messages` + Supabase Realtime untuk chat,
/// Supabase Storage + tabel `documents` (metadata & tingkat akses) untuk
/// brankas. Filter akses di sini hanya cermin RLS di backend.
class CommsDocsController extends ChangeNotifier {
  final AuthProjectController auth;

  final List<ChatMessage> _messages = [];
  final List<VaultDocument> _documents = [];
  final List<LetterRequest> _letters = [];

  CommsDocsController(this.auth) {
    _seed();
  }

  // ---------------------------------------------------------------------
  // Chat Hub
  // ---------------------------------------------------------------------

  List<ChatMessage> messages(String projectId, ChatRoomType room) {
    final divisionId = auth.effectiveDivisionId;
    return _messages.where((m) {
      if (m.projectId != projectId || m.room != room) return false;
      if (room == ChatRoomType.divisionInternal) {
        return m.divisionId == divisionId;
      }
      return true;
    }).toList(growable: false);
  }

  ChatMessage? lastMessage(String projectId, ChatRoomType room) {
    final list = messages(projectId, room);
    return list.isEmpty ? null : list.last;
  }

  bool sendMessage({
    required ChatRoomType room,
    required String text,
  }) {
    final project = auth.activeProject;
    final user = auth.currentUser;
    final cleaned = text.trim();
    if (project == null || user == null || cleaned.isEmpty) return false;
    if (!room.canAccess(auth.effectiveRole)) return false;

    final isEmergency = room == ChatRoomType.emergency;
    _messages.add(
      ChatMessage(
        id: 'msg-${DateTime.now().microsecondsSinceEpoch}',
        projectId: project.id,
        room: room,
        divisionId: room == ChatRoomType.divisionInternal
            ? auth.effectiveDivisionId
            : null,
        senderId: user.id,
        senderName: user.name,
        senderRoleLabel: auth.effectiveRole.shortLabel,
        text: cleaned,
        sentAt: DateTime.now(),
        isEmergency: isEmergency,
      ),
    );
    if (isEmergency) {
      auth.recordAudit(
        projectId: project.id,
        action: 'Mengirim siaran darurat: "$cleaned"',
      );
    }
    notifyListeners();
    return true;
  }

  /// Siaran darurat aktif terbaru untuk banner merah di Beranda.
  ChatMessage? activeEmergency(String projectId) {
    for (final m in _messages.reversed) {
      if (m.projectId == projectId && m.isEmergency && !m.isResolved) {
        return m;
      }
    }
    return null;
  }

  /// Keamanan, Koorlap, dan Ketua dapat menandai siaran telah ditangani.
  bool get canResolveEmergency =>
      auth.effectiveRole.isLeadership || auth.viewerIsSecurity;

  void resolveEmergency(String messageId) {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1) return;
    _messages[index] = _messages[index].copyWith(isResolved: true);
    auth.recordAudit(
      projectId: _messages[index].projectId,
      action: 'Menandai siaran darurat sudah ditangani',
    );
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Brankas Dokumen
  // ---------------------------------------------------------------------

  List<VaultDocument> _projectDocs(String projectId) {
    final list = _documents.where((d) => d.projectId == projectId).toList();
    list.sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
    return list;
  }

  List<VaultDocument> visibleDocuments(String projectId) {
    return _projectDocs(projectId)
        .where(
          (d) => d.canView(
            role: auth.effectiveRole,
            viewerDivisionId: auth.effectiveDivisionId,
            viewerIsSecurity: auth.viewerIsSecurity,
          ),
        )
        .toList(growable: false);
  }

  int hiddenDocumentCount(String projectId) =>
      _projectDocs(projectId).length - visibleDocuments(projectId).length;

  void uploadDocument({
    required String title,
    required DocumentCategory category,
    required DocumentAccess access,
    required String fileType,
  }) {
    final project = auth.activeProject;
    final user = auth.currentUser;
    if (project == null || user == null) return;
    final division = auth.effectiveDivision;
    _documents.add(
      VaultDocument(
        id: 'doc-${DateTime.now().microsecondsSinceEpoch}',
        projectId: project.id,
        title: title.trim(),
        category: category,
        access: access,
        divisionId: division?.id,
        divisionName: division?.name ?? 'Umum',
        uploadedBy: user.name,
        uploadedAt: DateTime.now(),
        fileType: fileType,
        sizeKb: 240,
      ),
    );
    auth.recordAudit(
      projectId: project.id,
      action: 'Mengunggah dokumen "${title.trim()}" ke Brankas',
    );
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Persuratan (README 13.5–13.6)
  // ---------------------------------------------------------------------

  List<LetterRequest> letters(String projectId) {
    final list = _letters.where((l) => l.projectId == projectId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  void submitLetterRequest({
    required String title,
    required String recipient,
    required String purpose,
    required DateTime neededBy,
  }) {
    final project = auth.activeProject;
    final user = auth.currentUser;
    if (project == null || user == null) return;
    _letters.add(
      LetterRequest(
        id: 'letter-${DateTime.now().microsecondsSinceEpoch}',
        projectId: project.id,
        title: title.trim(),
        recipient: recipient.trim(),
        purpose: purpose.trim(),
        divisionName: auth.effectiveDivision?.name ?? 'Umum',
        requestedBy: user.name,
        neededBy: neededBy,
        createdAt: DateTime.now(),
      ),
    );
    auth.recordAudit(
      projectId: project.id,
      action: 'Mengajukan permintaan surat "${title.trim()}"',
    );
    notifyListeners();
  }

  bool get canDraftLetters =>
      auth.viewerIsSecretariat || auth.effectiveRole.canManageProject;

  bool get canApproveLetters => auth.effectiveRole.canApproveDocuments;

  /// Surat yang disahkan otomatis tersimpan di Brankas Dokumen.
  void setLetterStatus(String id, LetterStatus status) {
    final index = _letters.indexWhere((l) => l.id == id);
    if (index == -1) return;
    final letter = _letters[index];
    _letters[index] = letter.copyWith(status: status);
    if (status == LetterStatus.approved) {
      _documents.add(
        VaultDocument(
          id: 'doc-letter-${letter.id}',
          projectId: letter.projectId,
          title: letter.title,
          category: DocumentCategory.surat,
          access: DocumentAccess.coordinators,
          divisionName: letter.divisionName,
          uploadedBy: auth.currentUser?.name ?? '-',
          uploadedAt: DateTime.now(),
          fileType: 'PDF',
          sizeKb: 180,
          isApproved: true,
        ),
      );
    }
    auth.recordAudit(
      projectId: letter.projectId,
      action: 'Surat "${letter.title}" → ${status.label}',
    );
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Data simulasi
  // ---------------------------------------------------------------------

  void _seed() {
    const pid = AuthProjectController.mainProjectId;
    final now = DateTime.now();
    DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));

    ChatMessage msg(
      String id,
      ChatRoomType room,
      String senderId,
      String sender,
      ProjectRole role,
      String text,
      int minutesAgo, {
      String? divisionId,
      String projectId = pid,
    }) {
      return ChatMessage(
        id: id,
        projectId: projectId,
        room: room,
        divisionId: divisionId,
        senderId: senderId,
        senderName: sender,
        senderRoleLabel: role.shortLabel,
        text: text,
        sentAt: ago(minutesAgo),
      );
    }

    _messages.addAll([
      msg('msg-001', ChatRoomType.allCommittee, 'user-argo-001',
          'Muhamad Argo Iman', ProjectRole.ketuaPelaksana,
          'Seluruh divisi harap memeriksa checklist hasil rapat perdana di tab Divisi Saya.',
          180),
      msg('msg-002', ChatRoomType.allCommittee, 'user-raka-003',
          'Raka Pratama', ProjectRole.koorlap,
          'Gladi bersih H-2 pukul 15.00 di aula. Mohon tiap koordinator hadir.',
          95),
      msg('msg-003', ChatRoomType.bphCoordinators, 'user-nabila-004',
          'Nabila Putri', ProjectRole.koordinatorDivisi,
          'Draf surat peminjaman aula sudah siap diajukan untuk persetujuan Ketua.',
          120),
      msg('msg-004', ChatRoomType.bphCoordinators, 'user-tari-005',
          'Tari Rahmawati', ProjectRole.koordinatorDivisi,
          'RAB tahap 1 sudah terkonsolidasi, mohon dicek sebelum Jumat.',
          60),
      msg('msg-005', ChatRoomType.divisionInternal, 'user-hafiz-002',
          'Hafiz Fayadh Ahmad', ProjectRole.koordinatorDivisi,
          'Cek ulang daftar barang pinjaman fakultas sebelum H-7.', 50,
          divisionId: 'div-semnas-logpub'),
      msg('msg-006', ChatRoomType.divisionInternal, 'user-salsa-008',
          'Salsa Nadia', ProjectRole.anggotaDivisi,
          'Siap kak, shot-list sesi pembukaan sudah aku update.', 42,
          divisionId: 'div-semnas-logpub'),
      msg('msg-007', ChatRoomType.divisionInternal, 'user-argo-001',
          'Muhamad Argo Iman', ProjectRole.ketuaPelaksana,
          'Rapat inti Kamis malam, bahas finalisasi tata tertib.', 30,
          divisionId: 'div-semnas-inti'),
      msg('msg-008', ChatRoomType.coordinatorDirect, 'user-dimas-006',
          'Dimas Pratama', ProjectRole.koordinatorDivisi,
          'Hafiz, permintaan dua mic cadangan sudah aku kirim lewat AIEM ya.',
          25),
    ]);

    VaultDocument doc(
      String id,
      String title,
      DocumentCategory category,
      DocumentAccess access,
      String division,
      String by,
      int daysAgo,
      String type,
      int kb, {
      String? divisionId,
      bool approved = true,
    }) {
      return VaultDocument(
        id: id,
        projectId: pid,
        title: title,
        category: category,
        access: access,
        divisionId: divisionId,
        divisionName: division,
        uploadedBy: by,
        uploadedAt: now.subtract(Duration(days: daysAgo)),
        fileType: type,
        sizeKb: kb,
        isApproved: approved,
      );
    }

    _documents.addAll([
      doc('doc-001', 'Catatan Rapat Pleno #1', DocumentCategory.notulensi,
          DocumentAccess.allCommittee, 'Sekretaris & Administrasi',
          'Nabila Putri', 4, 'PDF', 320),
      doc('doc-002', 'Surat Peminjaman Aula Gedung G', DocumentCategory.surat,
          DocumentAccess.coordinators, 'Sekretaris & Administrasi',
          'Nabila Putri', 3, 'PDF', 210),
      doc('doc-003', 'Draf Tata Tertib Peserta & Panitia',
          DocumentCategory.tataTertib, DocumentAccess.allCommittee,
          'Inti & Operasional Lapangan', 'Muhamad Argo Iman', 2, 'PDF', 180,
          approved: false),
      doc('doc-004', 'RAB Konsolidasi Tahap 1', DocumentCategory.keuangan,
          DocumentAccess.coordinators, 'Bendahara', 'Tari Rahmawati', 1,
          'XLSX', 96),
      doc('doc-005', 'Rekap Nota Reimbursement', DocumentCategory.keuangan,
          DocumentAccess.divisionOnly, 'Bendahara', 'Tari Rahmawati', 1,
          'ZIP', 2400,
          divisionId: 'div-semnas-bendahara'),
      doc('doc-006', 'Catatan Insiden & Pelanggaran', DocumentCategory.laporan,
          DocumentAccess.restricted, 'Logistik, Pubdok & Keamanan',
          'Hafiz Fayadh Ahmad', 1, 'PDF', 88),
      doc('doc-007', 'Brand Kit & Poster Utama', DocumentCategory.publikasi,
          DocumentAccess.allCommittee, 'Logistik, Pubdok & Keamanan',
          'Salsa Nadia', 2, 'ZIP', 5600),
      doc('doc-008', 'Template E-Sertifikat', DocumentCategory.sertifikat,
          DocumentAccess.coordinators, 'Sekretaris & Administrasi',
          'Nabila Putri', 0, 'PNG', 740,
          approved: false),
    ]);

    _letters.addAll([
      LetterRequest(
        id: 'letter-001',
        projectId: pid,
        title: 'Surat Peminjaman Aula Gedung G',
        recipient: 'Kepala Bagian Umum Fakultas',
        purpose: 'Peminjaman ruang utama beserta 150 kursi.',
        divisionName: 'Logistik, Pubdok & Keamanan',
        requestedBy: 'Hafiz Fayadh Ahmad',
        neededBy: now.add(const Duration(days: 4)),
        status: LetterStatus.approved,
        createdAt: now.subtract(const Duration(days: 4)),
      ),
      LetterRequest(
        id: 'letter-002',
        projectId: pid,
        title: 'Undangan Narasumber Utama',
        recipient: 'Narasumber Sesi Materi Utama',
        purpose: 'Permohonan kesediaan sebagai pembicara.',
        divisionName: 'Acara & Stage',
        requestedBy: 'Dimas Pratama',
        neededBy: now.add(const Duration(days: 2)),
        status: LetterStatus.drafted,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      LetterRequest(
        id: 'letter-003',
        projectId: pid,
        title: 'Izin Penggunaan Lahan Parkir',
        recipient: 'Satuan Pengamanan Kampus',
        purpose: 'Area parkir khusus narasumber dan tamu.',
        divisionName: 'Logistik, Pubdok & Keamanan',
        requestedBy: 'Salsa Nadia',
        neededBy: now.add(const Duration(days: 7)),
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
    ]);
  }
}
