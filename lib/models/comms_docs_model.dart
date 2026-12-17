import 'package:aiem/models/user_project_model.dart';

// Model Komunikasi Terpadu, Brankas Dokumen, Surat, dan Asisten AI.

/// Lima ruang komunikasi resmi AIEM (README Tahap 12).
enum ChatRoomType {
  allCommittee,
  bphCoordinators,
  divisionInternal,
  coordinatorDirect,
  emergency,
}

extension ChatRoomTypeExtension on ChatRoomType {
  String get label {
    switch (this) {
      case ChatRoomType.allCommittee:
        return 'Forum Semua Panitia';
      case ChatRoomType.bphCoordinators:
        return 'Room BPH & Koordinator';
      case ChatRoomType.divisionInternal:
        return 'Internal Divisi';
      case ChatRoomType.coordinatorDirect:
        return 'Direct Antar-Koordinator';
      case ChatRoomType.emergency:
        return 'Siaran Darurat';
    }
  }

  String get description {
    switch (this) {
      case ChatRoomType.allCommittee:
        return 'Pengumuman dan diskusi umum untuk seluruh panitia.';
      case ChatRoomType.bphCoordinators:
        return 'Koordinasi Ketua, Koorlap, dan seluruh Koordinator Divisi.';
      case ChatRoomType.divisionInternal:
        return 'Ruang kerja internal anggota satu divisi.';
      case ChatRoomType.coordinatorDirect:
        return 'Obrolan langsung lintas koordinator divisi.';
      case ChatRoomType.emergency:
        return 'Laporan & instruksi darurat. Bukan pengganti layanan darurat resmi.';
    }
  }

  bool canAccess(ProjectRole role) {
    switch (this) {
      case ChatRoomType.allCommittee:
      case ChatRoomType.divisionInternal:
      case ChatRoomType.emergency:
        return true;
      case ChatRoomType.bphCoordinators:
      case ChatRoomType.coordinatorDirect:
        return role.isCoordinatorOrAbove;
    }
  }
}

class ChatMessage {
  final String id;
  final String projectId;
  final ChatRoomType room;

  /// Diisi untuk ruang Internal Divisi agar pesan tidak bocor antar-divisi.
  final String? divisionId;
  final String senderId;
  final String senderName;
  final String senderRoleLabel;
  final String text;
  final DateTime sentAt;
  final bool isEmergency;
  final bool isResolved;

  const ChatMessage({
    required this.id,
    required this.projectId,
    required this.room,
    this.divisionId,
    required this.senderId,
    required this.senderName,
    required this.senderRoleLabel,
    required this.text,
    required this.sentAt,
    this.isEmergency = false,
    this.isResolved = false,
  });

  ChatMessage copyWith({bool? isResolved}) {
    return ChatMessage(
      id: id,
      projectId: projectId,
      room: room,
      divisionId: divisionId,
      senderId: senderId,
      senderName: senderName,
      senderRoleLabel: senderRoleLabel,
      text: text,
      sentAt: sentAt,
      isEmergency: isEmergency,
      isResolved: isResolved ?? this.isResolved,
    );
  }
}

enum DocumentCategory {
  surat,
  notulensi,
  tataTertib,
  keuangan,
  sertifikat,
  laporan,
  publikasi,
  blueprint, //add enum blueprint -H
  lainnya,
}

extension DocumentCategoryExtension on DocumentCategory {
  String get label {
    switch (this) {
      case DocumentCategory.surat:
        return 'Surat';
      case DocumentCategory.notulensi:
        return 'Catatan Rapat';
      case DocumentCategory.tataTertib:
        return 'Tata Tertib';
      case DocumentCategory.keuangan:
        return 'Keuangan';
      case DocumentCategory.sertifikat:
        return 'Sertifikat';
      case DocumentCategory.laporan:
        return 'Laporan';
      case DocumentCategory.publikasi:
        return 'Publikasi';
      case DocumentCategory.blueprint:
        return 'Blueprint';
      case DocumentCategory.lainnya:
        return 'Lainnya';
    }
  }
}

/// Tingkat akses dokumen. Dokumen sensitif tidak otomatis dibagikan.
enum DocumentAccess { allCommittee, coordinators, divisionOnly, restricted }

extension DocumentAccessExtension on DocumentAccess {
  String get label {
    switch (this) {
      case DocumentAccess.allCommittee:
        return 'Semua Panitia';
      case DocumentAccess.coordinators:
        return 'Koordinator+';
      case DocumentAccess.divisionOnly:
        return 'Internal Divisi';
      case DocumentAccess.restricted:
        return 'Terbatas';
    }
  }
}

class VaultDocument {
  final String id;
  final String projectId;
  final String title;
  final DocumentCategory category;
  final DocumentAccess access;
  final String? divisionId;
  final String divisionName;
  final String uploadedBy;
  final DateTime uploadedAt;
  final String fileType;
  final int sizeKb;
  final bool isApproved;

  const VaultDocument({
    required this.id,
    required this.projectId,
    required this.title,
    required this.category,
    required this.access,
    this.divisionId,
    required this.divisionName,
    required this.uploadedBy,
    required this.uploadedAt,
    required this.fileType,
    required this.sizeKb,
    this.isApproved = false,
  });

  String get sizeLabel =>
      sizeKb >= 1024 ? '${(sizeKb / 1024).toStringAsFixed(1)} MB' : '$sizeKb KB';

  /// Cermin aturan RLS di sisi tampilan. Backend tetap sumber kebenaran.
  bool canView({
    required ProjectRole role,
    required String? viewerDivisionId,
    required bool viewerIsSecurity,
  }) {
    switch (access) {
      case DocumentAccess.allCommittee:
        return true;
      case DocumentAccess.coordinators:
        return role.isCoordinatorOrAbove;
      case DocumentAccess.divisionOnly:
        return role == ProjectRole.ketuaPelaksana ||
            (divisionId != null && divisionId == viewerDivisionId);
      case DocumentAccess.restricted:
        return role.isLeadership || viewerIsSecurity;
    }
  }
}

enum LetterStatus { requested, drafted, approved, revision, rejected }

extension LetterStatusExtension on LetterStatus {
  String get label {
    switch (this) {
      case LetterStatus.requested:
        return 'Menunggu Draf Sekretaris';
      case LetterStatus.drafted:
        return 'Menunggu Persetujuan Ketua';
      case LetterStatus.approved:
        return 'Disahkan';
      case LetterStatus.revision:
        return 'Perlu Revisi';
      case LetterStatus.rejected:
        return 'Ditolak';
    }
  }
}

class LetterRequest {
  final String id;
  final String projectId;
  final String title;
  final String recipient;
  final String purpose;
  final String divisionName;
  final String requestedBy;
  final DateTime neededBy;
  final LetterStatus status;
  final DateTime createdAt;

  const LetterRequest({
    required this.id,
    required this.projectId,
    required this.title,
    required this.recipient,
    required this.purpose,
    required this.divisionName,
    required this.requestedBy,
    required this.neededBy,
    this.status = LetterStatus.requested,
    required this.createdAt,
  });

  LetterRequest copyWith({LetterStatus? status}) {
    return LetterRequest(
      id: id,
      projectId: projectId,
      title: title,
      recipient: recipient,
      purpose: purpose,
      divisionName: divisionName,
      requestedBy: requestedBy,
      neededBy: neededBy,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}

class AiChatMessage {
  final String text;
  final bool fromUser;
  final DateTime sentAt;

  /// Sumber data yang dipakai AI, ditampilkan agar jawaban dapat ditelusuri.
  final List<String> sources;
  final bool isFallback;

  const AiChatMessage({
    required this.text,
    required this.fromUser,
    required this.sentAt,
    this.sources = const [],
    this.isFallback = false,
  });
}
