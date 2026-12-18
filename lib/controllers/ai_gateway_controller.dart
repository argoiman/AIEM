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
/// diakses pengguna yang bertanya (README 25.3 — Contextual AI).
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
/// penyedia model secara langsung.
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
        message: 'Backend AIEM belum terhubung.',
      );
    }

    final token = await auth.getAccessToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        statusCode: 401,
        code: 'UNAUTHENTICATED',
        message: 'Token sesi tidak ditemukan.',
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

/// Fallback lokal berbasis aturan: tetap menjawab dari data proyek saat
/// backend sedang offline atau mode simulasi lokal aktif (README 26.4).
class LocalRuleBasedAiClient implements AiGatewayClient {
  final Duration latency;

  const LocalRuleBasedAiClient({
    this.latency = const Duration(milliseconds: 500),
  });

  @override
  Future<AiGatewayResponse> send(AiGatewayRequest request) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (request.task == AiTask.captionDraft) {
      return AiGatewayResponse(
        text: _caption(request),
        sources: const ['Data proyek'],
        isFallback: true,
        providerUsed: 'local_fallback',
      );
    }

    final q = request.prompt.toLowerCase();
    final picked = <String>[];
    void pickIf(bool cond, String key) {
      if (cond && request.context.containsKey(key)) picked.add(key);
    }

    pickIf(q.contains('progres') || q.contains('progress') || q.contains('divisi'), 'Progres');
    pickIf(
        q.contains('tugas') || q.contains('deadline') || q.contains('telat'),
        'Tugas divisi');
    pickIf(
        q.contains('rab') ||
            q.contains('anggaran') ||
            q.contains('uang') ||
            q.contains('keuangan') ||
            q.contains('reimburse'),
        'Keuangan');
    pickIf(
        q.contains('rundown') || q.contains('sesi') || q.contains('jadwal'),
        'Rundown');
    pickIf(q.contains('dokumen') || q.contains('surat'), 'Dokumen');
    pickIf(
        q.contains('desain') || q.contains('poster') || q.contains('pubdok'),
        'Pubdok');

    if (picked.isEmpty) {
      return AiGatewayResponse(
        text:
            'Saya bisa membantu merangkum progres, tugas, keuangan, rundown, dokumen, '
            'atau antrean desain proyek ini sesuai hak akses Anda sebagai ${request.roleLabel}. '
            'Coba tanyakan misalnya "Bagaimana progres divisi?" atau "Tugas apa yang mendekati deadline?"',
        isFallback: true,
        providerUsed: 'local_fallback',
      );
    }

    final buffer = StringBuffer();
    for (final key in picked) {
      buffer.writeln('• ${request.context[key]}');
    }
    buffer.write(
        '\nJawaban disusun dari data proyek yang boleh Anda akses. Mohon tinjau sebelum dijadikan keputusan.');
    return AiGatewayResponse(
      text: buffer.toString().trim(),
      sources: picked,
      isFallback: true,
      providerUsed: 'local_fallback',
    );
  }

  String _caption(AiGatewayRequest request) {
    final name = request.context['Nama acara'] ?? 'acara kami';
    final date = request.context['Tanggal'] ?? '';
    final place = request.context['Lokasi'] ?? '';
    final purpose = request.prompt;
    final where = place.isEmpty ? '' : ' di $place';
    switch (purpose) {
      case 'Open Registration':
        return 'Pendaftaran $name resmi DIBUKA! Catat tanggalnya: $date$where. '
            'Kuota terbatas — amankan kursimu lewat tautan di bio. #AIEM';
      case 'Pengingat H-1':
        return 'Besok kita bertemu di $name! Siapkan diri, datang tepat waktu$where, '
            'dan jangan lupa bawa semangat terbaikmu.';
      case 'Rilis Pers':
        return '[RILIS PERS] Panitia $name akan menyelenggarakan kegiatan pada $date$where. '
            'Kegiatan ini menghadirkan narasumber dan sesi diskusi untuk mahasiswa. '
            'Informasi lebih lanjut dapat menghubungi narahubung panitia.';
      default:
        return 'Ada yang seru sedang disiapkan: $name. Simpan tanggal $date dan nantikan info selanjutnya!';
    }
  }
}

/// Controller Asisten AI kontekstual + bantuan draf caption Pubdok.
class AiGatewayController extends ChangeNotifier {
  final AuthProjectController auth;
  final FinanceController finance;
  final RundownTimerController rundown;
  final CommsDocsController comms;
  final PubdokController pubdok;
  final AiGatewayClient primary;
  final AiGatewayClient fallback;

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
    AiGatewayClient? fallback,
  })  : primary = primary ?? BackendAiGatewayClient(auth: auth),
        fallback = fallback ?? const LocalRuleBasedAiClient();

  bool get isLoading => _isLoading;
  String? get lastProviderUsed => _lastProviderUsed;

  List<AiChatMessage> thread(String projectId) =>
      List.unmodifiable(_threads[projectId] ?? const []);

  void clearThread(String projectId) {
    _threads.remove(projectId);
    notifyListeners();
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
    final response = await _sendWithFallback(request);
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

  /// Draf caption untuk Pubdok. Hasil disimpan sebagai draf yang
  /// wajib ditinjau & disetujui manusia sebelum dipublikasikan.
  Future<void> draftCaption(String purpose) async {
    final project = auth.activeProject;
    if (project == null || _isLoading) return;
    _isLoading = true;
    notifyListeners();
    final response = await _sendWithFallback(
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

  Future<AiGatewayResponse> _sendWithFallback(AiGatewayRequest request) async {
    try {
      return await primary.send(request);
    } on ApiException catch (e) {
      // Jika backend menolak karena di luar domain atau kuota habis, sampaikan pesan backend langsung.
      if (e.statusCode == 400 || e.statusCode == 403 || e.statusCode == 429) {
        return AiGatewayResponse(
          text: e.message,
          sources: const ['Kebijakan Backend AIEM'],
          isFallback: false,
          providerUsed: 'backend_guard',
        );
      }
      return fallback.send(request);
    } catch (_) {
      return fallback.send(request);
    }
  }

  /// Membangun konteks sesuai hak akses (least privilege).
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
          'Progres divisi ${division.name} ${p.formattedPercentage} (${p.tasksCompleted}/${p.tasksTotal} tugas selesai). '
          'Progres divisi lain tidak termasuk hak akses Anda.';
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
          'Total RAB ${Fmt.rupiah(s.totalRab)} dari pagu ${Fmt.rupiah(s.budgetCeiling)} '
          '(${s.isOverCeiling ? "melebihi" : "sisa"} ${Fmt.rupiah(s.ceilingVariance.abs())}). '
          'Saldo kas ${Fmt.rupiah(s.balance)}, realisasi ${s.realizationPercent.toStringAsFixed(1)}%.';
    } else {
      final mine = finance.visibleReimbursements(project.id);
      ctx['Keuangan'] =
          'Detail RAB proyek hanya untuk Ketua, Koorlap, dan Bendahara. '
          'Anda memiliki ${mine.length} pengajuan reimbursement yang dapat dilihat.';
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
        '${open.length} request desain belum selesai: ${open.map((d) => "${d.title} (${d.status.label})").join("; ")}.';

    return ctx;
  }
}
