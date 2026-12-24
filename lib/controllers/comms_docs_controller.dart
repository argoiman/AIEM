import 'dart:async';
import 'dart:convert';
import 'dart:io' show Directory, File, Platform, WebSocket;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:aiem/config/api_config.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/comms_docs_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/services/local_notification_service.dart';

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

  final Map<String, String> _roomIdByKey = {};
  WebSocket? _ws;
  StreamSubscription<dynamic>? _wsSub;
  Timer? _wsPingTimer;
  Timer? _wsReconnectTimer;
  String? _wsProjectId;
  bool _disposed = false;

  CommsDocsController(this.auth, {bool enableLocalSeed = false}) {
    if (enableLocalSeed) {
      _seed();
    }
  }

  bool get isRealtimeConnected => _ws != null && _ws!.readyState == WebSocket.open;

  String _roomKey(String projectId, ChatRoomType room, {String? divisionId}) {
    if (room == ChatRoomType.divisionInternal) {
      return '$projectId::${room.name}::${divisionId ?? auth.effectiveDivisionId ?? ""}';
    }
    return '$projectId::${room.name}';
  }

  String _backendRoomType(ChatRoomType room) {
    switch (room) {
      case ChatRoomType.allCommittee:
        return 'all_committee';
      case ChatRoomType.bphCoordinators:
        return 'bph_coordinators';
      case ChatRoomType.divisionInternal:
        return 'division_internal';
      case ChatRoomType.coordinatorDirect:
        return 'direct_coordinator';
      case ChatRoomType.emergency:
        return 'emergency_broadcast';
    }
  }

  void disconnectRealtime() {
    _wsReconnectTimer?.cancel();
    _wsReconnectTimer = null;
    _wsPingTimer?.cancel();
    _wsPingTimer = null;
    _wsSub?.cancel();
    _wsSub = null;
    try {
      _ws?.close();
    } catch (_) {}
    _ws = null;
    _wsProjectId = null;
  }

  Future<void> _connectRealtime(String projectId) async {
    if (kIsWeb || _disposed || !auth.isBackendConnected || auth.apiClient == null) {
      return;
    }
    if (_wsProjectId == projectId && isRealtimeConnected) return;
    disconnectRealtime();
    _wsProjectId = projectId;

    try {
      final token = await auth.getAccessToken();
      if (token == null || token.isEmpty) return;

      final ticketResp = await auth.apiClient!.post(
        '/projects/$projectId/ws/ticket',
        accessToken: token,
      );
      if (ticketResp is! Map<String, dynamic>) return;
      final ticket = ticketResp['ticket']?.toString();
      if (ticket == null || ticket.isEmpty) return;

      final base = ApiConfig.apiBaseUrl.replaceFirst(RegExp(r'/+$'), '');
      final wsBase = base.startsWith('https://')
          ? base.replaceFirst('https://', 'wss://')
          : base.replaceFirst('http://', 'ws://');
      final wsUrl = '$wsBase/ws/projects/$projectId?ticket=${Uri.encodeQueryComponent(ticket)}';

      final socket = await WebSocket.connect(wsUrl);
      if (_disposed || _wsProjectId != projectId) {
        await socket.close();
        return;
      }
      _ws = socket;
      _wsPingTimer = Timer.periodic(const Duration(seconds: 25), (_) {
        if (_ws != null && _ws!.readyState == WebSocket.open) {
          try {
            _ws!.add('ping');
          } catch (_) {}
        }
      });

      _wsSub = socket.listen(
        (raw) {
          if (raw is! String || raw == 'pong') return;
          try {
            final decoded = jsonDecode(raw);
            if (decoded is! Map<String, dynamic>) return;
            if (decoded['event_type'] == 'chat.message.created' &&
                decoded['data'] is Map<String, dynamic>) {
              _handleIncomingWsMessage(
                projectId,
                decoded['data'] as Map<String, dynamic>,
              );
            }
          } catch (_) {}
        },
        onDone: () {
          _ws = null;
          _wsPingTimer?.cancel();
          if (!_disposed &&
              auth.isBackendConnected &&
              auth.activeProject?.id == projectId) {
            _wsReconnectTimer?.cancel();
            _wsReconnectTimer = Timer(
              const Duration(seconds: 3),
              () => _connectRealtime(projectId),
            );
          }
        },
        onError: (_) {
          _ws = null;
        },
      );
      notifyListeners();
    } catch (_) {
      if (!_disposed &&
          auth.isBackendConnected &&
          auth.activeProject?.id == projectId) {
        _wsReconnectTimer?.cancel();
        _wsReconnectTimer = Timer(
          const Duration(seconds: 5),
          () => _connectRealtime(projectId),
        );
      }
    }
  }

  void _handleIncomingWsMessage(String projectId, Map<String, dynamic> m) {
    final msgId = m['id']?.toString();
    if (msgId == null || msgId.isEmpty) return;
    if (_messages.any((existing) => existing.id == msgId)) return;

    final rType = _parseRoomType(m['room_type']?.toString());
    final divId = m['division_id']?.toString();
    final roomId = m['room_id']?.toString();
    if (roomId != null && roomId.isNotEmpty) {
      _roomIdByKey[_roomKey(projectId, rType, divisionId: divId)] = roomId;
    }

    final senderId = m['sender_user_id']?.toString() ?? '';
    final isMe = senderId == auth.currentUser?.id;
    final content = m['content']?.toString() ?? '';

    // Ganti pesan optimistik jika pengirim & isi sama baru saja dikirim
    final optimisticIdx = _messages.lastIndexWhere(
      (x) =>
          x.id.startsWith('local-msg-') &&
          x.projectId == projectId &&
          x.room == rType &&
          x.senderId == senderId &&
          x.text == content,
    );

    final incoming = ChatMessage(
      id: msgId,
      projectId: projectId,
      room: rType,
      divisionId: divId,
      senderId: senderId,
      senderName: m['sender_name']?.toString() ??
          (isMe ? (auth.currentUser?.name ?? 'Anda') : 'Panitia'),
      senderRoleLabel: isMe ? auth.effectiveRole.shortLabel : 'Tim',
      text: content,
      sentAt:
          DateTime.tryParse(m['created_at']?.toString() ?? '')?.toLocal() ??
              DateTime.now(),
      isEmergency: rType == ChatRoomType.emergency,
    );

    if (optimisticIdx != -1) {
      _messages[optimisticIdx] = incoming;
    } else {
      _messages.add(incoming);
      // Tampilkan notifikasi asli di HP saat pesan baru masuk dari anggota lain / siaran darurat
      if (!isMe || incoming.isEmergency) {
        LocalNotificationService.instance.show(
          title: incoming.isEmergency
              ? '🚨 Siaran Darurat • ${incoming.senderName}'
              : '💬 ${incoming.room.label} • ${incoming.senderName}',
          body: incoming.text,
          isEmergency: incoming.isEmergency,
        );
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    disconnectRealtime();
    super.dispose();
  }

  ChatRoomType _parseRoomType(String? v) {
    switch (v) {
      case 'bph_coordinators':
      case 'coordinator':
        return ChatRoomType.bphCoordinators;
      case 'division_internal':
        return ChatRoomType.divisionInternal;
      case 'direct_coordinator':
        return ChatRoomType.coordinatorDirect;
      case 'emergency_broadcast':
        return ChatRoomType.emergency;
      default:
        return ChatRoomType.allCommittee;
    }
  }

  /// Muat chat rooms/messages, dokumen brankas, dan permintaan surat dari FastAPI backend.
  Future<void> loadProject(String projectId) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    final token = await auth.getAccessToken();
    if (token == null || token.isEmpty) return;

    try {
      final roomsResp = await auth.apiClient!.get(
        '/projects/$projectId/communications/rooms',
        accessToken: token,
      );
      if (roomsResp is List) {
        _messages.removeWhere((m) => m.projectId == projectId);
        for (final r in roomsResp) {
          if (r is! Map<String, dynamic>) continue;
          final roomId = r['id']?.toString();
          if (roomId == null) continue;
          final rType = _parseRoomType(r['room_type']?.toString());
          final divId = r['division_id']?.toString();
          _roomIdByKey[_roomKey(projectId, rType, divisionId: divId)] = roomId;

          final msgsResp = await auth.apiClient!.get(
            '/projects/$projectId/communications/rooms/$roomId/messages?limit=50',
            accessToken: token,
          );
          if (msgsResp is List) {
            for (final m in msgsResp) {
              if (m is! Map<String, dynamic>) continue;
              final senderId = m['sender_user_id']?.toString() ?? '';
              final isMe = senderId == auth.currentUser?.id;
              _messages.add(
                ChatMessage(
                  id: m['id'].toString(),
                  projectId: projectId,
                  room: rType,
                  divisionId: divId,
                  senderId: senderId,
                  senderName: m['sender_name']?.toString() ??
                      (isMe ? (auth.currentUser?.name ?? 'Anda') : 'Panitia'),
                  senderRoleLabel: isMe ? auth.effectiveRole.shortLabel : 'Tim',
                  text: m['content']?.toString() ?? '',
                  sentAt: DateTime.tryParse(m['created_at']?.toString() ?? '')
                          ?.toLocal() ??
                      DateTime.now(),
                  isEmergency: rType == ChatRoomType.emergency,
                ),
              );
            }
          }
        }
      }
    } catch (_) {}

    try {
      final docsResp = await auth.apiClient!.get(
        '/projects/$projectId/documents',
        accessToken: token,
      );
      if (docsResp is List) {
        _documents.removeWhere((d) => d.projectId == projectId);
        for (final d in docsResp) {
          if (d is! Map<String, dynamic>) continue;
          final cat = switch (d['category']?.toString()) {
            'proposal' => DocumentCategory.laporan,
            'finance' => DocumentCategory.keuangan,
            'blueprint' => DocumentCategory.blueprint,
            'minutes' => DocumentCategory.notulensi,
            'letter' => DocumentCategory.surat,
            'certificate' => DocumentCategory.sertifikat,
            'publication' => DocumentCategory.publikasi,
            _ => DocumentCategory.lainnya,
          };
          final acc = switch (d['visibility']?.toString()) {
            'coordinator_up' || 'coordinators' => DocumentAccess.coordinators,
            'division_only' || 'division_internal' => DocumentAccess.divisionOnly,
            'restricted' => DocumentAccess.restricted,
            _ => DocumentAccess.allCommittee,
          };
          final fileKey = d['file_key']?.toString() ?? 'file.pdf';
          final ext = fileKey.contains('.')
              ? fileKey.split('.').last.toUpperCase()
              : 'PDF';
          final divId = d['division_id']?.toString();
          _documents.add(
            VaultDocument(
              id: d['id'].toString(),
              projectId: projectId,
              title: d['title']?.toString() ?? 'Dokumen',
              category: cat,
              access: acc,
              divisionId: divId,
              divisionName: auth.divisionById(divId)?.name ?? 'Umum',
              uploadedBy: 'Panitia',
              uploadedAt:
                  DateTime.tryParse(d['created_at']?.toString() ?? '')
                          ?.toLocal() ??
                      DateTime.now(),
              fileType: ext,
              sizeKb: 240,
              isApproved: d['internal_stamp_code'] != null,
            ),
          );
        }
      }
    } catch (_) {}

    try {
      final lettersResp = await auth.apiClient!.get(
        '/projects/$projectId/document-requests',
        accessToken: token,
      );
      if (lettersResp is List) {
        _letters.removeWhere((l) => l.projectId == projectId);
        for (final l in lettersResp) {
          if (l is! Map<String, dynamic>) continue;
          final st = switch (l['status']?.toString()) {
            'drafted' => LetterStatus.drafted,
            'submitted' => LetterStatus.drafted,
            'approved' => LetterStatus.approved,
            'revision_needed' => LetterStatus.revision,
            'rejected' => LetterStatus.rejected,
            _ => LetterStatus.requested,
          };
          final divId = l['requester_division_id']?.toString();
          _letters.add(
            LetterRequest(
              id: l['id'].toString(),
              projectId: projectId,
              title: l['title']?.toString() ?? 'Surat',
              recipient: l['letter_type']?.toString() ?? 'Umum',
              purpose: l['notes']?.toString() ?? '',
              divisionName: auth.divisionById(divId)?.name ?? 'Divisi',
              requestedBy: 'Panitia',
              neededBy: DateTime.now().add(const Duration(days: 5)),
              status: st,
              createdAt: DateTime.tryParse(l['created_at']?.toString() ?? '')
                      ?.toLocal() ??
                  DateTime.now(),
            ),
          );
        }
      }
    } catch (_) {}

    notifyListeners();
    _connectRealtime(projectId);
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
    final divId =
        room == ChatRoomType.divisionInternal ? auth.effectiveDivisionId : null;
    final localId = 'local-msg-${DateTime.now().microsecondsSinceEpoch}';
    _messages.add(
      ChatMessage(
        id: localId,
        projectId: project.id,
        room: room,
        divisionId: divId,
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
    _syncSendMessage(project.id, room, cleaned, localId: localId, divisionId: divId);
    return true;
  }

  Future<void> _syncSendMessage(
    String projectId,
    ChatRoomType room,
    String text, {
    required String localId,
    String? divisionId,
  }) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    try {
      final token = await auth.getAccessToken();
      if (token == null || token.isEmpty) return;

      final key = _roomKey(projectId, room, divisionId: divisionId);
      String? roomId = _roomIdByKey[key];
      if (roomId == null) {
        final created = await auth.apiClient!.post(
          '/projects/$projectId/communications/rooms',
          accessToken: token,
          body: {
            'room_type': _backendRoomType(room),
            'name': room == ChatRoomType.divisionInternal
                ? 'Internal ${auth.effectiveDivision?.name ?? "Divisi"}'
                : room.label,
            if (room == ChatRoomType.divisionInternal && divisionId != null)
              'division_id': divisionId,
          },
        );
        if (created is Map<String, dynamic> && created['id'] != null) {
          roomId = created['id'].toString();
          _roomIdByKey[key] = roomId;
        }
      }
      if (roomId == null) return;

      final saved = await auth.apiClient!.post(
        '/projects/$projectId/communications/rooms/$roomId/messages',
        accessToken: token,
        body: {'content': text},
      );
      if (saved is Map<String, dynamic> && saved['id'] != null) {
        final savedId = saved['id'].toString();
        final idx = _messages.indexWhere((m) => m.id == localId);
        if (idx != -1 && !_messages.any((m) => m.id == savedId)) {
          _messages[idx] = ChatMessage(
            id: savedId,
            projectId: projectId,
            room: room,
            divisionId: divisionId,
            senderId: saved['sender_user_id']?.toString() ?? auth.currentUser?.id ?? '',
            senderName: saved['sender_name']?.toString() ?? auth.currentUser?.name ?? 'Anda',
            senderRoleLabel: auth.effectiveRole.shortLabel,
            text: saved['content']?.toString() ?? text,
            sentAt: DateTime.tryParse(saved['created_at']?.toString() ?? '')
                    ?.toLocal() ??
                DateTime.now(),
            isEmergency: room == ChatRoomType.emergency,
          );
          notifyListeners();
        }
      }
    } catch (_) {}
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
    _syncUploadDoc(project.id, title.trim(), category, access, fileType);
  }

  /// Unggah berkas fisik asli (PDF, DOCX, XLSX, PNG, JPG, SVG, dll.) via MultipartRequest
  /// ke `POST /projects/{project_id}/documents/upload`.
  Future<bool> uploadPhysicalDocument({
    required String title,
    required DocumentCategory category,
    required DocumentAccess access,
    required String filename,
    required Uint8List bytes,
  }) async {
    final project = auth.activeProject;
    final user = auth.currentUser;
    if (project == null || user == null) return false;

    final ext = filename.contains('.')
        ? filename.split('.').last.toUpperCase()
        : 'FILE';

    if (!auth.isBackendConnected || auth.apiClient == null) {
      uploadDocument(
        title: title,
        category: category,
        access: access,
        fileType: ext,
      );
      return true;
    }

    final token = await auth.getAccessToken();
    if (token == null || token.isEmpty) {
      throw StateError('Sesi login tidak ditemukan. Silakan masuk kembali.');
    }

    final backendCat = switch (category) {
      DocumentCategory.laporan => 'proposal',
      DocumentCategory.keuangan => 'finance',
      DocumentCategory.blueprint => 'blueprint',
      DocumentCategory.notulensi => 'minutes',
      DocumentCategory.surat => 'letter',
      DocumentCategory.sertifikat => 'certificate',
      DocumentCategory.publikasi => 'publication',
      DocumentCategory.tataTertib => 'other',
      DocumentCategory.lainnya => 'other',
    };
    final backendVis = switch (access) {
      DocumentAccess.allCommittee => 'all_committee',
      DocumentAccess.coordinators => 'coordinator_up',
      DocumentAccess.divisionOnly => 'division_only',
      DocumentAccess.restricted => 'restricted',
    };

    final base = ApiConfig.apiBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/projects/${project.id}/documents/upload');
    final req = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..fields['title'] = title.trim()
      ..fields['category'] = backendCat
      ..fields['visibility'] = backendVis
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: filename),
      );

    final streamed = await req.send().timeout(const Duration(seconds: 30));
    final resp = await http.Response.fromStream(streamed);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      String msg = 'Gagal mengunggah berkas (HTTP ${resp.statusCode}).';
      try {
        final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
        if (decoded is Map && decoded['error'] is Map) {
          msg = decoded['error']['message']?.toString() ?? msg;
        }
      } catch (_) {}
      throw Exception(msg);
    }

    await loadProject(project.id);
    return true;
  }

  /// Mengunduh berkas fisik asli dari `GET /projects/{id}/documents/{doc_id}/download`
  /// ke folder publik Download Android (atau temp directory di desktop).
  Future<File> downloadDocumentFile(VaultDocument doc) async {
    final token = await auth.getAccessToken();
    if (token == null || token.isEmpty) {
      throw StateError('Sesi login tidak ditemukan.');
    }
    final base = ApiConfig.apiBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.parse(
      '$base/projects/${doc.projectId}/documents/${doc.id}/download',
    );
    final resp = await http.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 30));

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      String msg = 'Gagal mengunduh berkas (HTTP ${resp.statusCode}).';
      try {
        final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
        if (decoded is Map && decoded['error'] is Map) {
          msg = decoded['error']['message']?.toString() ?? msg;
        }
      } catch (_) {}
      throw Exception(msg);
    }

    Directory outDir = Directory.systemTemp;
    if (!kIsWeb && Platform.isAndroid) {
      final dl = Directory('/storage/emulated/0/Download');
      if (await dl.exists()) outDir = dl;
    }
    final cleanName = doc.title
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .trim();
    final ext = doc.fileType.toLowerCase();
    final fileName = cleanName.toLowerCase().endsWith('.$ext')
        ? cleanName
        : '$cleanName.$ext';
    final file = File('${outDir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(resp.bodyBytes, flush: true);
    return file;
  }

  Future<void> _syncUploadDoc(
    String projectId,
    String title,
    DocumentCategory category,
    DocumentAccess access,
    String fileType,
  ) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    try {
      final token = await auth.getAccessToken();
      if (token == null || token.isEmpty) return;
      final backendCat = switch (category) {
        DocumentCategory.laporan => 'proposal',
        DocumentCategory.keuangan => 'finance',
        DocumentCategory.blueprint => 'blueprint',
        DocumentCategory.notulensi => 'minutes',
        DocumentCategory.surat => 'letter',
        DocumentCategory.sertifikat => 'certificate',
        DocumentCategory.publikasi => 'publication',
        DocumentCategory.tataTertib => 'other',
        DocumentCategory.lainnya => 'other',
      };
      final backendVis = switch (access) {
        DocumentAccess.allCommittee => 'all_committee',
        DocumentAccess.coordinators => 'coordinator_up',
        DocumentAccess.divisionOnly => 'division_only',
        DocumentAccess.restricted => 'restricted',
      };
      await auth.apiClient!.post(
        '/projects/$projectId/documents',
        accessToken: token,
        body: {
          'title': title,
          'category': backendCat,
          'visibility': backendVis,
          'file_key': 'vault/${title.toLowerCase().replaceAll(' ', '_')}.${fileType.toLowerCase()}',
        },
      );
    } catch (_) {}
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
    _syncCreateLetter(project.id, title.trim(), recipient.trim(), purpose.trim());
  }

  Future<void> _syncCreateLetter(
    String projectId,
    String title,
    String recipient,
    String purpose,
  ) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    try {
      final token = await auth.getAccessToken();
      if (token == null || token.isEmpty) return;
      await auth.apiClient!.post(
        '/projects/$projectId/document-requests',
        accessToken: token,
        body: {
          'letter_type': recipient.isEmpty ? 'umum' : recipient,
          'title': title,
          'notes': purpose,
        },
      );
      await loadProject(projectId);
    } catch (_) {}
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
    _syncLetterStatus(letter.projectId, id, status);
  }

  Future<void> _syncLetterStatus(
    String projectId,
    String requestId,
    LetterStatus status,
  ) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    try {
      final token = await auth.getAccessToken();
      if (token == null || token.isEmpty) return;
      if (status == LetterStatus.drafted) {
        await auth.apiClient!.post(
          '/projects/$projectId/document-requests/$requestId/submit',
          accessToken: token,
        );
      } else if (status == LetterStatus.approved) {
        await auth.apiClient!.post(
          '/projects/$projectId/document-requests/$requestId/approve',
          accessToken: token,
        );
      } else if (status == LetterStatus.revision ||
          status == LetterStatus.rejected) {
        await auth.apiClient!.post(
          '/projects/$projectId/document-requests/$requestId/reject',
          accessToken: token,
          body: {'revision_notes': 'Perlu revisi oleh sekretariat'},
        );
      }
    } catch (_) {}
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
