import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:pixelarticons/pixel.dart';

/// Pemetaan visual (ikon & warna) untuk model domain. Ditaruh di View
/// agar Model tetap bebas dari dependensi Flutter UI.
extension CapabilityModuleStyle on CapabilityModule {
  IconData get icon {
    switch (this) {
      case CapabilityModule.taskChecklist:
        return Pixel.checkboxon;
      case CapabilityModule.documentsLetters:
        return Pixel.filetext;
      case CapabilityModule.financeRab:
        return Pixel.wallet;
      case CapabilityModule.blueprint2d:
        return Pixel.grid3x3;
      case CapabilityModule.logisticsInventory:
        return Pixel.archive;
      case CapabilityModule.rundownCoordination:
        return Pixel.hourglass;
      case CapabilityModule.medicalP3k:
        return Pixel.heart;
      case CapabilityModule.securityEmergency:
        return Pixel.shield;
      case CapabilityModule.publicationDocumentation:
        return Pixel.camera;
      case CapabilityModule.communication:
        return Pixel.messagetext;
    }
  }

  Color get color {
    switch (this) {
      case CapabilityModule.taskChecklist:
      case CapabilityModule.rundownCoordination:
      case CapabilityModule.communication:
        return AppColors.primary;
      case CapabilityModule.financeRab:
      case CapabilityModule.logisticsInventory:
        return AppColors.success;
      case CapabilityModule.documentsLetters:
      case CapabilityModule.blueprint2d:
        return AppColors.warning;
      case CapabilityModule.medicalP3k:
      case CapabilityModule.securityEmergency:
      case CapabilityModule.publicationDocumentation:
        return AppColors.danger;
    }
  }
}

extension ProjectRoleStyle on ProjectRole {
  Color get color {
    switch (this) {
      case ProjectRole.ketuaPelaksana:
        return AppColors.primary;
      case ProjectRole.koorlap:
        return AppColors.danger;
      case ProjectRole.koordinatorDivisi:
        return AppColors.success;
      case ProjectRole.anggotaDivisi:
        return AppColors.warning;
    }
  }

  IconData get icon {
    switch (this) {
      case ProjectRole.ketuaPelaksana:
        return Pixel.crown;
      case ProjectRole.koorlap:
        return Pixel.megaphone;
      case ProjectRole.koordinatorDivisi:
        return Pixel.users;
      case ProjectRole.anggotaDivisi:
        return Pixel.user;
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
