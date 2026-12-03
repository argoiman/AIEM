import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/user_project_model.dart';

class ChatHubView extends StatefulWidget {
  final AuthProjectController controller;
  final ProjectModel project;

  const ChatHubView({
    super.key,
    required this.controller,
    required this.project,
  });

  @override
  State<ChatHubView> createState() => _ChatHubViewState();
}

class _ChatHubViewState extends State<ChatHubView> {
  String _selectedRoomId = 'room_all';
  final _messageController = TextEditingController();

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  List<({String id, String title, bool allowed})> _availableRooms() {
    final role = widget.controller.effectiveRole;
    final isCoordinatorOrLead = role == ProjectRole.ketuaPelaksana ||
        role == ProjectRole.koorlap ||
        role == ProjectRole.koordinatorDivisi;

    return [
      (id: 'room_all', title: '1. Forum Semua Panitia', allowed: true),
      (
        id: 'room_bph',
        title: '2. Room BPH & Koordinator Divisi',
        allowed: isCoordinatorOrLead,
      ),
      (
        id: 'room_division',
        title:
            '3. Internal Divisi (${widget.controller.effectiveDivision?.name ?? "Umum"})',
        allowed: true,
      ),
      (
        id: 'room_direct_koor',
        title: '4. Direct Chat Antar-Koordinator',
        allowed: isCoordinatorOrLead,
      ),
      (
        id: 'room_emergency',
        title: '5. Saluran Siaran Darurat',
        allowed: true,
      ),
    ];
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;
    widget.controller.sendChatMessage(
      roomId: _selectedRoomId,
      text: _messageController.text,
      isEmergency: _selectedRoomId == 'room_emergency',
    );
    _messageController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final rooms = _availableRooms();
    final activeRoom = rooms.firstWhere(
      (r) => r.id == _selectedRoomId && r.allowed,
      orElse: () => rooms.first,
    );
    if (activeRoom.id != _selectedRoomId) {
      _selectedRoomId = activeRoom.id;
    }

    final messages = widget.controller.messagesForRoom(_selectedRoomId);

    return Column(
      children: [
        Container(
          color: AppTheme.cardBackground,
          padding: const EdgeInsets.all(12),
          child: DropdownButtonFormField<String>(
            initialValue: _selectedRoomId,
            decoration: const InputDecoration(
              labelText: 'Ruang Komunikasi (5 Kanal Resmi AIEM)',
            ),
            items: rooms
                .map(
                  (room) => DropdownMenuItem<String>(
                    value: room.id,
                    enabled: room.allowed,
                    child: Text(
                      room.allowed
                          ? room.title
                          : '${room.title} [Terkunci untuk Anggota]',
                      style: TextStyle(
                        fontSize: 13,
                        color: room.allowed
                            ? AppTheme.textPrimary
                            : AppTheme.textSecondary,
                      ),
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedRoomId = value);
              }
            },
          ),
        ),
        const Divider(),
        Expanded(
          child: messages.isEmpty
              ? const Center(
                  child: Text(
                    'Belum ada pesan pada ruang komunikasi ini.',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: msg.isEmergency
                            ? const Color(0xFFFEF2F2)
                            : AppTheme.cardBackground,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: msg.isEmergency
                              ? const Color(0xFFFECACA)
                              : AppTheme.borderColor,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${msg.senderName} • ${msg.senderRoleLabel}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: msg.isEmergency
                                  ? const Color(0xFFB91C1C)
                                  : AppTheme.primaryColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            msg.text,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        const Divider(),
        Container(
          color: AppTheme.cardBackground,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  decoration: InputDecoration(
                    hintText: _selectedRoomId == 'room_emergency'
                        ? 'Tulis laporan / instruksi darurat...'
                        : 'Tulis pesan koordinasi...',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _sendMessage,
                child: const Text('Kirim'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}