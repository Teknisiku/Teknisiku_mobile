import 'package:flutter/material.dart';
import 'package:teknisiku/service/chat_service.dart'; // Pastikan path import ini benar sesuai project-mu

class ChatListPage extends StatelessWidget {
  const ChatListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B), // Warna Deep Blue latar belakang utama
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              
              // ==========================================
              // 1. SEARCH BAR
              // ==========================================
              TextField(
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Cari toko disini atau toko disini',
                  hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  filled: true,
                  fillColor: const Color(0xFF0A192F),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF1E75E5)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF1E3A8A)),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ==========================================
              // 2. FILTER MENU (Semua / Belum Dibaca)
              // ==========================================
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.sort, color: Colors.white),
                    onPressed: () {},
                  ),
                  ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E75E5), // Tombol Aktif Biru
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    child: const Text('Semua', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () {},
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF1E3A8A)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    child: const Text('Belum dibaca', style: TextStyle(color: Colors.grey)),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ==========================================
              // 3. LIST DAFTAR CHAT (Menggunakan Singleton ChatService)
              // ==========================================
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  // Pemanggilan fungsi disesuaikan dengan pola Singleton menggunakan ChatService()
                  future: ChatService().getDummyChats(), 
                  builder: (context, snapshot) {
                    // Kondisi saat data sedang loading (efek delay 1 detik)
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Color(0xFFFF8C00)), // Loading warna Orange
                      );
                    }

                    // Kondisi jika terjadi error atau data dummy kosong
                    if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(
                        child: Text(
                          "Belum ada pesan",
                          style: TextStyle(color: Colors.grey),
                        ),
                      );
                    }

                    // Kondisi saat data berhasil didapatkan
                    final chatList = snapshot.data!;

                    return ListView.builder(
                      itemCount: chatList.length,
                      physics: const BouncingScrollPhysics(),
                      itemBuilder: (context, index) {
                        final chat = chatList[index];
                        final int unreadCount = chat['unread_count'] ?? 0;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: _buildChatItem(
                            name: chat['store_name'] ?? '',
                            location: chat['store_location'] ?? '',
                            message: chat['last_message'] ?? '',
                            timeOrBadge: unreadCount > 0 ? unreadCount.toString() : (chat['time'] ?? ''),
                            hasBadge: unreadCount > 0,
                            avatarUrl: chat['store_avatar'] ?? '',
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // WIDGET HELPER: ITEM CARD CHAT
  // ==========================================
  Widget _buildChatItem({
    required String name,
    required String location,
    required String message,
    required String timeOrBadge,
    required bool hasBadge,
    required String avatarUrl,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F), // Biru gelap kontainer sesuai mockup
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Bagian Foto Profil Toko
          CircleAvatar(
            radius: 24,
            backgroundColor: const Color(0xFF1E3A8A),
            backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
            child: avatarUrl.isEmpty ? const Icon(Icons.person, color: Colors.grey) : null,
          ),
          const SizedBox(width: 12),
          
          // Bagian Informasi Teks (Nama, Lokasi, Isi Chat)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name, 
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on, color: Colors.grey, size: 14),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        location, 
                        style: const TextStyle(color: Colors.grey, fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  style: const TextStyle(color: Color(0xFF8892B0), fontSize: 13),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          
          // Bagian Indikator Waktu / Jumlah Pesan Belum Dibaca
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (hasBadge) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFF8C00), // Badge Orange menyala sesuai gambar
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    timeOrBadge, 
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
              ] else ...[
                Text(
                  timeOrBadge,
                  textAlign: TextAlign.right,
                  style: const TextStyle(color: Colors.grey, fontSize: 10),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}