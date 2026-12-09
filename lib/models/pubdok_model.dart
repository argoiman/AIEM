// Model modul Publikasi & Dokumentasi (README Bagian 18).

enum DesignAssetType { poster, twibbon, nametag, sertifikat, backdrop, lainnya }

extension DesignAssetTypeExtension on DesignAssetType {
  String get label {
    switch (this) {
      case DesignAssetType.poster:
        return 'Poster';
      case DesignAssetType.twibbon:
        return 'Twibbon';
      case DesignAssetType.nametag:
        return 'Nametag';
      case DesignAssetType.sertifikat:
        return 'Sertifikat';
      case DesignAssetType.backdrop:
        return 'Backdrop';
      case DesignAssetType.lainnya:
        return 'Lainnya';
    }
  }
}

enum DesignRequestStatus { queued, inProgress, waitingRevision, done }

extension DesignRequestStatusExtension on DesignRequestStatus {
  String get label {
    switch (this) {
      case DesignRequestStatus.queued:
        return 'Antrean';
      case DesignRequestStatus.inProgress:
        return 'Dikerjakan';
      case DesignRequestStatus.waitingRevision:
        return 'Menunggu Revisi';
      case DesignRequestStatus.done:
        return 'Selesai';
    }
  }

  DesignRequestStatus? get next {
    switch (this) {
      case DesignRequestStatus.queued:
        return DesignRequestStatus.inProgress;
      case DesignRequestStatus.inProgress:
        return DesignRequestStatus.waitingRevision;
      case DesignRequestStatus.waitingRevision:
        return DesignRequestStatus.done;
      case DesignRequestStatus.done:
        return null;
    }
  }
}

class DesignRequest {
  final String id;
  final String projectId;
  final String requesterName;
  final String requesterDivision;
  final DesignAssetType type;
  final String title;
  final String brief;
  final DateTime deadline;
  final DesignRequestStatus status;
  final String? resultLink;

  const DesignRequest({
    required this.id,
    required this.projectId,
    required this.requesterName,
    required this.requesterDivision,
    required this.type,
    required this.title,
    required this.brief,
    required this.deadline,
    this.status = DesignRequestStatus.queued,
    this.resultLink,
  });

  DesignRequest copyWith({DesignRequestStatus? status, String? resultLink}) {
    return DesignRequest(
      id: id,
      projectId: projectId,
      requesterName: requesterName,
      requesterDivision: requesterDivision,
      type: type,
      title: title,
      brief: brief,
      deadline: deadline,
      status: status ?? this.status,
      resultLink: resultLink ?? this.resultLink,
    );
  }
}

class ShotListItem {
  final String id;
  final String projectId;
  final String sessionTitle;
  final String moment;
  final bool isCaptured;
  final String? capturedBy;

  const ShotListItem({
    required this.id,
    required this.projectId,
    required this.sessionTitle,
    required this.moment,
    this.isCaptured = false,
    this.capturedBy,
  });

  ShotListItem copyWith({bool? isCaptured, String? capturedBy}) {
    return ShotListItem(
      id: id,
      projectId: projectId,
      sessionTitle: sessionTitle,
      moment: moment,
      isCaptured: isCaptured ?? this.isCaptured,
      capturedBy: capturedBy,
    );
  }
}

enum PublicationPhase { teaser, openRegistration, reminderH1, liveReport, postEvent }

extension PublicationPhaseExtension on PublicationPhase {
  String get label {
    switch (this) {
      case PublicationPhase.teaser:
        return 'Teaser';
      case PublicationPhase.openRegistration:
        return 'Open Registration';
      case PublicationPhase.reminderH1:
        return 'Pengingat H-1';
      case PublicationPhase.liveReport:
        return 'Live Report';
      case PublicationPhase.postEvent:
        return 'Pasca-Acara';
    }
  }
}

enum PublicationPlatform { instagram, tiktok, youtube, media, drive }

extension PublicationPlatformExtension on PublicationPlatform {
  String get label {
    switch (this) {
      case PublicationPlatform.instagram:
        return 'Instagram';
      case PublicationPlatform.tiktok:
        return 'TikTok';
      case PublicationPlatform.youtube:
        return 'YouTube';
      case PublicationPlatform.media:
        return 'Media';
      case PublicationPlatform.drive:
        return 'Drive';
    }
  }
}

class PublicationScheduleItem {
  final String id;
  final String projectId;
  final PublicationPhase phase;
  final PublicationPlatform platform;
  final String title;
  final DateTime scheduledAt;
  final String? link;

  const PublicationScheduleItem({
    required this.id,
    required this.projectId,
    required this.phase,
    required this.platform,
    required this.title,
    required this.scheduledAt,
    this.link,
  });

  bool get isPublished => link != null && link!.isNotEmpty;

  PublicationScheduleItem copyWith({String? link}) {
    return PublicationScheduleItem(
      id: id,
      projectId: projectId,
      phase: phase,
      platform: platform,
      title: title,
      scheduledAt: scheduledAt,
      link: link ?? this.link,
    );
  }
}

/// Draf caption/rilis pers. Hasil AI wajib ditinjau (human-in-the-loop).
class CaptionDraft {
  final String id;
  final String projectId;
  final String purpose;
  final String text;
  final bool generatedByAi;
  final bool approved;
  final DateTime createdAt;

  const CaptionDraft({
    required this.id,
    required this.projectId,
    required this.purpose,
    required this.text,
    required this.generatedByAi,
    this.approved = false,
    required this.createdAt,
  });

  CaptionDraft copyWith({String? text, bool? approved}) {
    return CaptionDraft(
      id: id,
      projectId: projectId,
      purpose: purpose,
      text: text ?? this.text,
      generatedByAi: generatedByAi,
      approved: approved ?? this.approved,
      createdAt: createdAt,
    );
  }
}
