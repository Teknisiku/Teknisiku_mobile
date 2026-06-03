import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class NotificationPage extends StatelessWidget {
  const NotificationPage({super.key});

  // DATA DUMMY
  final List<Map<String, dynamic>> dummyNotifications = const [
    {
      'title': 'Pandu Tukang Sihir',
      'body': 'mengirim 5 pesan ke anda',
      'time': '07:40',
      'is_read': false,
      'type': 'user', // untuk menentukan icon atau foto
    },
    {
      'title': 'Pandu Tukang Sihir',
      'body': 'mengirim 5 pesan ke anda',
      'time': '07:40',
      'is_read': false,
      'type': 'user',
    },
    {
      'title': 'Laptop Ngegame',
      'body': 'Siap diambil di Golden Service Semarang',
      'time': '06:40',
      'is_read': true,
      'type': 'device',
    },
  ];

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
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: dummyNotifications.length,
        itemBuilder: (context, index) {
          final item = dummyNotifications[index];

          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _buildNotificationItem(
              title: item['title'],
              body: item['body'],
              time: item['time'],
              isRead: item['is_read'],
              type: item['type'],
              onDelete: () => _showDeleteDialog(context),
              onTap: () {},
            ),
          );
        },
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
            // LOGIC ICON/PHOTO
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                type == 'user' ? Icons.person : Icons.laptop_mac,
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

  Future<bool?> _showDeleteDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        title: const Text("Hapus", style: TextStyle(color: Colors.white)),
        content: const Text("Yakin ingin menghapus?", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hapus", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }
}