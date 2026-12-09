import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Pemetaan visual (ikon & warna) untuk model domain. Ditaruh di View
/// agar Model tetap bebas dari dependensi Flutter UI.
extension CapabilityModuleStyle on CapabilityModule {
  IconData get icon {
    switch (this) {
      case CapabilityModule.taskChecklist:
        return Iconsax.tick_square_copy;
      case CapabilityModule.documentsLetters:
        return Iconsax.document_text_copy;
      case CapabilityModule.financeRab:
        return Iconsax.wallet_2_copy;
      case CapabilityModule.blueprint2d:
        return Iconsax.grid_1_copy;
      case CapabilityModule.logisticsInventory:
        return Iconsax.archive_book_copy;
      case CapabilityModule.rundownCoordination:
        return Iconsax.timer_1_copy;
      case CapabilityModule.medicalP3k:
        return Iconsax.health_copy;
      case CapabilityModule.securityEmergency:
        return Iconsax.shield_tick_copy;
      case CapabilityModule.publicationDocumentation:
        return Iconsax.camera_copy;
      case CapabilityModule.communication:
        return Iconsax.messages_2_copy;
    }
  }

  /// Modul dibedakan lewat ikon; warnanya tetap keluarga merek agar
  /// warna semantik (bahaya/peringatan/sukses) hanya berarti status.
  Color get color {
    switch (this) {
      case CapabilityModule.taskChecklist:
      case CapabilityModule.rundownCoordination:
      case CapabilityModule.communication:
      case CapabilityModule.publicationDocumentation:
        return AppColors.primary;
      case CapabilityModule.financeRab:
      case CapabilityModule.logisticsInventory:
      case CapabilityModule.documentsLetters:
      case CapabilityModule.blueprint2d:
      case CapabilityModule.medicalP3k:
      case CapabilityModule.securityEmergency:
        return AppColors.secondary;
    }
  }
}

extension ProjectRoleStyle on ProjectRole {
  Color get color {
    switch (this) {
      case ProjectRole.ketuaPelaksana:
        return AppColors.navy;
      case ProjectRole.koorlap:
        return AppColors.primary;
      case ProjectRole.koordinatorDivisi:
        return AppColors.identity[2];
      case ProjectRole.anggotaDivisi:
        return AppColors.identity[7];
    }
  }

  IconData get icon {
    switch (this) {
      case ProjectRole.ketuaPelaksana:
        return Iconsax.crown_1_copy;
      case ProjectRole.koorlap:
        return Iconsax.volume_high_copy;
      case ProjectRole.koordinatorDivisi:
        return Iconsax.people_copy;
      case ProjectRole.anggotaDivisi:
        return Iconsax.user_copy;
    }
  }
}

extension TaskStatusStyle on TaskStatus {
  Color get color {
    switch (this) {
      case TaskStatus.requested:
        return AppColors.warning;
      case TaskStatus.todo:
        return AppColors.muted;
      case TaskStatus.inProgress:
        return AppColors.primary;
      case TaskStatus.waiting:
        return AppColors.warning;
      case TaskStatus.done:
        return AppColors.success;
      case TaskStatus.cancelled:
        return AppColors.danger;
    }
  }
}

extension TaskPriorityStyle on TaskPriority {
  Color get color {
    switch (this) {
      case TaskPriority.low:
        return AppColors.muted;
      case TaskPriority.medium:
        return AppColors.primary;
      case TaskPriority.high:
        return AppColors.danger;
    }
  }
}

/// Warna khusus tiap divisi, ditentukan dari urutannya di proyek
/// sehingga setiap divisi dalam satu proyek mendapat warna berbeda.
extension ProjectDivisionColors on ProjectModel {
  int divisionIndex({String? id, String? name}) => divisions.indexWhere(
        (d) => (id != null && d.id == id) || (id == null && d.name == name),
      );

  Color divisionColor({String? id, String? name}) {
    final index = divisionIndex(id: id, name: name);
    return index < 0 ? AppColors.muted : AppColors.identityAt(index);
  }
}
