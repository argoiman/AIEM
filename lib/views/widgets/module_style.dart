import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/user_project_model.dart';

/// Pemetaan visual (ikon & warna) untuk model domain. Ditaruh di View
/// agar Model tetap bebas dari dependensi Flutter UI.
extension CapabilityModuleStyle on CapabilityModule {
  IconData get icon {
    switch (this) {
      case CapabilityModule.taskChecklist:
        return Icons.checklist_rounded;
      case CapabilityModule.documentsLetters:
        return Icons.description_outlined;
      case CapabilityModule.financeRab:
        return Icons.account_balance_wallet_outlined;
      case CapabilityModule.blueprint2d:
        return Icons.grid_on_rounded;
      case CapabilityModule.logisticsInventory:
        return Icons.inventory_2_outlined;
      case CapabilityModule.rundownCoordination:
        return Icons.timer_outlined;
      case CapabilityModule.medicalP3k:
        return Icons.medical_services_outlined;
      case CapabilityModule.securityEmergency:
        return Icons.shield_outlined;
      case CapabilityModule.publicationDocumentation:
        return Icons.photo_camera_outlined;
      case CapabilityModule.communication:
        return Icons.forum_outlined;
    }
  }

  Color get color {
    switch (this) {
      case CapabilityModule.taskChecklist:
      case CapabilityModule.rundownCoordination:
      case CapabilityModule.communication:
        return AppColors.blue;
      case CapabilityModule.financeRab:
      case CapabilityModule.logisticsInventory:
        return AppColors.green;
      case CapabilityModule.documentsLetters:
      case CapabilityModule.blueprint2d:
        return AppColors.yellow;
      case CapabilityModule.medicalP3k:
      case CapabilityModule.securityEmergency:
      case CapabilityModule.publicationDocumentation:
        return AppColors.red;
    }
  }
}

extension ProjectRoleStyle on ProjectRole {
  Color get color {
    switch (this) {
      case ProjectRole.ketuaPelaksana:
        return AppColors.blue;
      case ProjectRole.koorlap:
        return AppColors.red;
      case ProjectRole.koordinatorDivisi:
        return AppColors.green;
      case ProjectRole.anggotaDivisi:
        return AppColors.yellow;
    }
  }

  IconData get icon {
    switch (this) {
      case ProjectRole.ketuaPelaksana:
        return Icons.workspace_premium_outlined;
      case ProjectRole.koorlap:
        return Icons.campaign_outlined;
      case ProjectRole.koordinatorDivisi:
        return Icons.groups_2_outlined;
      case ProjectRole.anggotaDivisi:
        return Icons.person_outline;
    }
  }
}

extension TaskStatusStyle on TaskStatus {
  Color get color {
    switch (this) {
      case TaskStatus.requested:
        return AppColors.yellow;
      case TaskStatus.todo:
        return AppColors.muted;
      case TaskStatus.inProgress:
        return AppColors.blue;
      case TaskStatus.waiting:
        return AppColors.yellow;
      case TaskStatus.done:
        return AppColors.green;
      case TaskStatus.cancelled:
        return AppColors.red;
    }
  }
}

extension TaskPriorityStyle on TaskPriority {
  Color get color {
    switch (this) {
      case TaskPriority.low:
        return AppColors.muted;
      case TaskPriority.medium:
        return AppColors.blue;
      case TaskPriority.high:
        return AppColors.red;
    }
  }
}
