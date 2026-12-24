import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/controllers/comms_docs_controller.dart';
import 'package:aiem/controllers/finance_excel_controller.dart';
import 'package:aiem/controllers/pubdok_controller.dart';
import 'package:aiem/controllers/rundown_timer_controller.dart';
import 'package:aiem/models/comms_docs_model.dart';
import 'package:aiem/models/pubdok_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/services/api_client.dart';

enum AiTask { contextualQa, captionDraft }

/// Permintaan ke AI Gateway. Konteks hanya berisi data yang boleh
/// diakses pengguna yang bertanya (Contextual AI + RBAC).
class AiGatewayRequest {
  final AiTask task;
  final String prompt;
  final String projectId;
  final String roleLabel;
  final Map<String, String> context;

  const AiGatewayRequest({
    required this.task,
    required this.prompt,
    required this.projectId,
    required this.roleLabel,
    required this.context,
  });

  Map<String, dynamic> toJson() => {
        'task': task.name,
        'prompt': prompt,
        'project_id': projectId,
        'role': roleLabel,
        'context': context,
      };
}

class AiGatewayResponse {
  final String text;
  final List<String> sources;
  final bool isFallback;
  final String? providerUsed;

  const AiGatewayResponse({
    required this.text,
    this.sources = const [],
    this.isFallback = false,
    this.providerUsed,
  });
}

/// Satu pintu ke backend AI. View/controller tidak pernah memanggil
/// penyedia model secara langsung dan tidak menggunakan respons lokal/dummy.
abstract class AiGatewayClient {
  Future<AiGatewayResponse> send(AiGatewayRequest request);
}

/// Klien HTTP langsung ke FastAPI AIEM Backend AI Gateway:
/// - `POST /api/v1/projects/{project_id}/ai/assistant/query`
/// - `POST /api/v1/projects/{project_id}/ai/pubdok/copy-draft`
class BackendAiGatewayClient implements AiGatewayClient {
  final AuthProjectController auth;

  const BackendAiGatewayClient({required this.auth});

  @override
  Future<AiGatewayResponse> send(AiGatewayRequest request) async {
    final apiClient = auth.apiClient;
    if (apiClient == null || !auth.isBackendConnected) {
      throw const ApiException(
        statusCode: 0,
        code: 'BACKEND_OFFLINE',
        message: 'Backend AIEM belum terhubung. Pastikan server FastAPI aktif.',
      );
    }

    final token = await auth.getAccessToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        statusCode: 401,
        code: 'UNAUTHENTICATED',
        message: 'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }

    final path = request.task == AiTask.captionDraft
        ? '/projects/${request.projectId}/ai/pubdok/copy-draft'
        : '/projects/${request.projectId}/ai/assistant/query';

    final response = await apiClient.post(
      path,
      accessToken: token,
      body: {'prompt': request.prompt},
    );

    if (response is! Map<String, dynamic>) {
      throw const FormatException('Respons AI Gateway backend tidak valid.');
    }

    final output = response['output'];
    String text = '';
    if (output is Map<String, dynamic>) {
      text = output['text']?.toString().trim() ?? '';
    } else if (output is String) {
      text = output.trim();
    }
    if (text.isEmpty) {
      throw const FormatException('Respons AI Gateway backend kosong.');
    }

    final scopes = (response['context_scopes'] as List?)
            ?.map((e) => _scopeLabel(e.toString()))
            .toList() ??
        const <String>[];

    final provider = response['provider_used']?.toString();
    return AiGatewayResponse(
      text: text,
      sources: scopes,
      isFallback: response['fallback_used'] == true,
      providerUsed: provider,
    );
  }

  String _scopeLabel(String scope) {
    switch (scope) {
      case 'project':
        return 'Info Proyek';
      case 'divisions':
        return 'Divisi';
      case 'tasks_summary':
        return 'Tugas & Progres';
      case 'rundown_summary':
        return 'Rundown';
      case 'finance_rab_items':
        return 'Keuangan & RAB';
      case 'pubdok_requests':
        return 'Pubdok';
      case 'restricted_incidents':
        return 'Keamanan';
      default:
        return scope;
    }
  }
}

/// Controller Asisten AI kontekstual + bantuan draf caption Pubdok.
/// Sepenuhnya terhubung ke FastAPI AI Gateway (tanpa fallback lokal/dummy).
class AiGatewayController extends ChangeNotifier {
  final AuthProjectController auth;
  final FinanceController finance;
  final RundownTimerController rundown;
  final CommsDocsController comms;
  final PubdokController pubdok;
  final AiGatewayClient primary;

  final Map<String, List<AiChatMessage>> _threads = {};
  bool _isLoading = false;
  String? _lastProviderUsed;

  AiGatewayController({
    required this.auth,
    required this.finance,
    required this.rundown,
    required this.comms,
    required this.pubdok,
    AiGatewayClient? primary,
  }) : primary = primary ?? BackendAiGatewayClient(auth: auth);

  bool get isLoading => _isLoading;
  String? get lastProviderUsed => _lastProviderUsed;

  List<AiChatMessage> thread(String projectId) =>
      List.unmodifiable(_threads[projectId] ?? const []);

  /// Muat riwayat percakapan SatarVen AI dari MySQL untuk proyek aktif.
  Future<void> loadHistory(String projectId) async {
    final apiClient = auth.apiClient;
    if (apiClient == null || !auth.isBackendConnected) return;
    final token = await auth.getAccessToken();
    if (token == null || token.isEmpty) return;
    try {
      final resp = await apiClient.get(
        '/projects/$projectId/ai/assistant/history',
        accessToken: token,
      );
      if (resp is! List) return;
      final restored = <AiChatMessage>[];
      for (final row in resp) {
        if (row is! Map<String, dynamic>) continue;
        final prompt = row['prompt']?.toString().trim() ?? '';
        final answer = row['answer']?.toString().trim() ?? '';
        if (answer.isEmpty) continue;
        final ts = DateTime.tryParse(row['created_at']?.toString() ?? '')
                ?.toLocal() ??
            DateTime.now();
        final scopes = (row['context_scopes'] as List?)
                ?.map((e) => _scopeLabel(e.toString()))
                .toList() ??
            const <String>[];
        if (prompt.isNotEmpty) {
          restored.add(
            AiChatMessage(text: prompt, fromUser: true, sentAt: ts),
          );
        }
        restored.add(
          AiChatMessage(
            text: answer,
            fromUser: false,
            sentAt: ts,
            sources: scopes,
            isFallback: row['fallback_used'] == true,
          ),
        );
      }
      _threads[projectId] = restored;
      notifyListeners();
    } catch (_) {}
  }

  String _scopeLabel(String scope) {
    switch (scope) {
      case 'project':
        return 'Info Proyek';
      case 'divisions':
        return 'Divisi';
      case 'tasks_summary':
        return 'Tugas & Progres';
      case 'rundown_summary':
        return 'Rundown';
      case 'finance_rab_items':
        return 'Keuangan & RAB';
      case 'pubdok_requests':
        return 'Pubdok';
      case 'restricted_incidents':
        return 'Keamanan';
      default:
        return scope;
    }
  }

  void clearThread(String projectId) {
    _threads.remove(projectId);
    notifyListeners();
    final apiClient = auth.apiClient;
    if (apiClient != null && auth.isBackendConnected) {
      auth.getAccessToken().then((token) {
        if (token != null && token.isNotEmpty) {
          apiClient
              .delete('/projects/$projectId/ai/assistant/history',
                  accessToken: token)
              .catchError((_) => null);
        }
      });
    }
  }

  Future<void> ask(String question) async {
    final project = auth.activeProject;
    final cleaned = question.trim();
    if (project == null || cleaned.isEmpty || _isLoading) return;

    final list = _threads.putIfAbsent(project.id, () => []);
    list.add(AiChatMessage(text: cleaned, fromUser: true, sentAt: DateTime.now()));
    _isLoading = true;
    notifyListeners();

    final request = AiGatewayRequest(
      task: AiTask.contextualQa,
      prompt: cleaned,
      projectId: project.id,
      roleLabel: auth.effectiveRole.label,
      context: buildContext(project),
    );
    final response = await _sendToBackend(request);
    _lastProviderUsed = response.providerUsed;
    list.add(
      AiChatMessage(
        text: response.text,
        fromUser: false,
        sentAt: DateTime.now(),
        sources: response.sources,
        isFallback: response.isFallback,
      ),
    );
    _isLoading = false;
    notifyListeners();
  }

  /// Draf caption untuk Pubdok dari AI Gateway backend (human-in-the-loop).
  Future<void> draftCaption(String purpose) async {
    final project = auth.activeProject;
    if (project == null || _isLoading) return;
    _isLoading = true;
    notifyListeners();
    final response = await _sendToBackend(
      AiGatewayRequest(
        task: AiTask.captionDraft,
        prompt: purpose,
        projectId: project.id,
        roleLabel: auth.effectiveRole.label,
        context: {
          'Nama acara': project.name,
          'Tanggal': Fmt.date(project.eventDate),
          'Lokasi': project.location ?? '',
        },
      ),
    );
    _lastProviderUsed = response.providerUsed;
    pubdok.addCaptionDraft(
      purpose: purpose,
      text: response.text,
      generatedByAi: true,
    );
    _isLoading = false;
    notifyListeners();
  }

  /// Generate rekomendasi tugas per divisi sesuai brief acara dari AI Gateway backend.
  Future<Map<String, dynamic>> generateDivisionTaskPlan({
    required String eventOverview,
    required String eventScope,
    required int targetParticipants,
    required String preparationDuration,
    required String keyRequirements,
    List<String> focusDivisionIds = const [],
  }) async {
    final project = auth.activeProject;
    final apiClient = auth.apiClient;
    if (project == null || apiClient == null || !auth.isBackendConnected) {
      throw const ApiException(
        statusCode: 0,
        code: 'BACKEND_OFFLINE',
        message: 'Backend AIEM belum terhubung.',
      );
    }
    final token = await auth.getAccessToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        statusCode: 401,
        code: 'UNAUTHENTICATED',
        message: 'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }
    final response = await apiClient.post(
      '/projects/${project.id}/ai/tasks/generate',
      accessToken: token,
      body: {
        'event_overview': eventOverview,
        'event_scope': eventScope,
        'target_participants': targetParticipants,
        'preparation_duration': preparationDuration,
        'key_requirements': keyRequirements,
        'focus_division_ids': focusDivisionIds,
      },
    );
    if (response is! Map<String, dynamic>) {
      throw const FormatException('Respons AI Task Generator tidak valid.');
    }
    _lastProviderUsed = response['provider_used']?.toString();
    notifyListeners();
    return response;
  }

  /// Simpan daftar tugas rekomendasi (yang diceklis / ditambahkan manual) ke MySQL.
  Future<int> applyGeneratedTasks({
    String? jobId,
    required List<Map<String, dynamic>> tasks,
  }) async {
    final project = auth.activeProject;
    final apiClient = auth.apiClient;
    if (project == null || apiClient == null || !auth.isBackendConnected) {
      throw const ApiException(
        statusCode: 0,
        code: 'BACKEND_OFFLINE',
        message: 'Backend AIEM belum terhubung.',
      );
    }
    final token = await auth.getAccessToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        statusCode: 401,
        code: 'UNAUTHENTICATED',
        message: 'Sesi login tidak ditemukan.',
      );
    }
    final response = await apiClient.post(
      '/projects/${project.id}/ai/tasks/apply',
      accessToken: token,
      body: {
        if (jobId != null && jobId.isNotEmpty) 'job_id': jobId,
        'tasks': tasks,
      },
    );
    await auth.refreshProjectTasks(project.id);
    if (response is Map<String, dynamic>) {
      return (response['created_count'] as num?)?.toInt() ?? tasks.length;
    }
    return tasks.length;
  }

  Future<AiGatewayResponse> _sendToBackend(AiGatewayRequest request) async {
    try {
      return await primary.send(request);
    } on ApiException catch (e) {
      return AiGatewayResponse(
        text: e.message,
        sources: const ['AIEM Backend Gateway'],
        isFallback: false,
        providerUsed: e.code,
      );
    } catch (e) {
      return AiGatewayResponse(
        text: 'Gagal terhubung ke AIEM Backend Gateway: $e',
        sources: const ['AIEM Backend Gateway'],
        isFallback: false,
        providerUsed: 'error',
      );
    }
  }

  /// Membangun ringkasan konteks lokal sebagai metadata tambahan.
  Map<String, String> buildContext(ProjectModel project) {
    final role = auth.effectiveRole;
    final division = auth.effectiveDivision;
    final ctx = <String, String>{};

    if (role.canViewAllProgress) {
      final parts = project.divisions.map((d) {
        final p = auth.progressForDivision(d);
        return '${d.name} ${p.formattedPercentage}';
      }).join(', ');
      final stats = auth.statsFor(project);
      ctx['Progres'] =
          'Progres keseluruhan ${stats.overallProgress.toStringAsFixed(0)}%. Per divisi: $parts.';
    } else if (division != null) {
      final p = auth.progressForDivision(division);
      ctx['Progres'] =
          'Progres divisi ${division.name} ${p.formattedPercentage} (${p.tasksCompleted}/${p.tasksTotal} tugas selesai).';
    }

    if (division != null) {
      final now = DateTime.now();
      final tasks = auth
          .tasksForDivision(project.id, division.id)
          .where((t) => t.countsTowardProgress && !t.isCompleted)
          .toList();
      final overdue = tasks.where((t) => t.isOverdue(now)).map((t) => t.title);
      final soon = tasks.where((t) => t.isDueSoon(now)).map((t) => t.title);
      ctx['Tugas divisi'] =
          '${tasks.length} tugas aktif di ${division.name}. '
          'Terlambat: ${overdue.isEmpty ? "tidak ada" : overdue.join("; ")}. '
          'Mendekati deadline (≤3 hari): ${soon.isEmpty ? "tidak ada" : soon.join("; ")}.';
    }

    if (role.isLeadership || auth.viewerIsTreasury) {
      final s = finance.summary(project.id);
      ctx['Keuangan'] =
          'Total RAB ${Fmt.rupiah(s.totalRab)} dari pagu ${Fmt.rupiah(s.budgetCeiling)}. '
          'Saldo kas ${Fmt.rupiah(s.balance)}, realisasi ${s.realizationPercent.toStringAsFixed(1)}%.';
    }

    final now = DateTime.now();
    final live = rundown.liveSession(project.id);
    final next = rundown.nextSession(project.id);
    ctx['Rundown'] =
        '${live != null ? "Sesi berlangsung: ${live.title}. " : ""}'
        '${next != null ? "Sesi berikutnya: ${next.title} pukul ${Fmt.time(next.plannedStart)}. " : ""}'
        'Total Event Delta ${Fmt.delta(rundown.totalDelta(project.id, now))}.';

    final docs = comms.visibleDocuments(project.id);
    final pendingLetters = comms
        .letters(project.id)
        .where((l) => l.status != LetterStatus.approved)
        .length;
    ctx['Dokumen'] =
        '${docs.length} dokumen dapat Anda akses di Brankas. $pendingLetters permintaan surat masih diproses.';

    final design = pubdok.designRequests(project.id);
    final open = design.where((d) => d.status != DesignRequestStatus.done);
    ctx['Pubdok'] =
        '${open.length} request desain belum selesai.';

    return ctx;
  }
}
