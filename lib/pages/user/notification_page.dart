import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:teknisiku/service/notification_service.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final NotificationService _notificationService = NotificationService();
  Key _streamKey = UniqueKey();

  String _formatTime(String? createdAt) {
    if (createdAt == null) return '';
    try {
      final dateTime = DateTime.parse(createdAt).toLocal();
      return DateFormat('HH:mm').format(dateTime);
    } catch (e) {
      return '';
    }
  }

  Future<void> _handleRefresh() async {
    setState(() {
      _streamKey = UniqueKey(); // Force recreate the stream
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        title: const Text('Notifikasi', 
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF020C1B),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _handleRefresh,
          )
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _handleRefresh,
        color: const Color(0xFFFF8C00),
        backgroundColor: const Color(0xFF0A192F),
        child: StreamBuilder<List<Map<String, dynamic>>>(
          key: _streamKey,
          stream: _notificationService.getNotificationStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return ListView( // Wrap in ListView for RefreshIndicator
                children: [
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.7,
                    child: Center(
                      child: Text('Error: ${snapshot.error}', 
                          style: const TextStyle(color: Colors.red)),
                    ),
                  ),
                ],
              );
            }

            final notifications = snapshot.data ?? [];

            if (notifications.isEmpty) {
              return ListView(
                children: [
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.7,
                    child: const Center(
                      child: Text('Tidak ada notifikasi', 
                          style: TextStyle(color: Colors.white70, fontSize: 16)),
                    ),
                  ),
                ],
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final item = notifications[index];

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _buildNotificationItem(
                    title: item['title'] ?? 'Notifikasi',
                    body: item['body'] ?? '',
                    time: _formatTime(item['created_at']),
                    isRead: item['is_read'] ?? false,
                    type: item['type'] ?? 'default',
                    onDelete: () => _showDeleteDialog(context, item['id'].toString()),
                    onTap: () async {
                      if (item['is_read'] == false) {
                        await _notificationService.markAsRead(item['id'].toString());
                        // Stream should update automatically, but we can nudge if needed
                      }
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildNotificationItem({
    required String title,
    required String body,
    required String time,
    required bool isRead,
    required String type,
    required VoidCallback onDelete,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isRead ? const Color(0xFF0A192F) : const Color(0xFF14293D),
          borderRadius: BorderRadius.circular(16),
          border: isRead 
              ? Border.all(color: Colors.white10) 
              : Border.all(color: const Color(0xFFFF8C00).withOpacity(0.5)),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                type == 'user' ? Icons.person : (type == 'transaksi' ? Icons.receipt_long : Icons.notifications),
                color: Colors.white70,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(body, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 6),
                  Text(time, style: const TextStyle(color: Colors.grey, fontSize: 10)),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.grey),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDeleteDialog(BuildContext context, String notifId) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        title: const Text("Hapus", style: TextStyle(color: Colors.white)),
        content: const Text("Yakin ingin menghapus?", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Batal")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Hapus", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (result == true) {
      final success = await _notificationService.deleteNotification(notifId);
      if (success) {
        // If real-time stream is slow, we nudge it
        setState(() {
          _streamKey = UniqueKey();
        });
      }
    }
  }
}