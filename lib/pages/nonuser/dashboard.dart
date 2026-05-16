import 'package:flutter/material.dart';

class NonUserDashboardPage extends StatefulWidget {
  const NonUserDashboardPage({super.key});

  @override
  State<NonUserDashboardPage> createState() => _NonUserDashboardPageState();
}

class _NonUserDashboardPageState extends State<NonUserDashboardPage> {
  String _selectedFilter = "Semua";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B), // Deep Blue Background
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. HEADER ROW (Logo & Notifikasi)
                _buildHeader(),
                const SizedBox(height: 24),

                // 2. RINGKASAN PEKERJAAN TEXT
                const Text(
                  "Ringkasan Pekerjaan",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

                // 3. GRID UTAMA STATISTIK RINGKASAN
                _buildStatsGrid(),
                const SizedBox(height: 24),

                // 4. SEARCH BAR
                _buildSearchBar(),
                const SizedBox(height: 16),

                // 5. FILTER TABS (Semua, Express, Regular)
                _buildFilterTabs(),
                const SizedBox(height: 20),

                // 6. LIST ANTRIAN PEKERJAAN (Menggunakan ListView agar tidak overflow)
                _buildJobCard(
                  name: "Ray Afkar",
                  date: "20 April 2026  22.30",
                  device: "Macbook Pro M4",
                  serviceType: "Express  < 1 Hari",
                  statusText: "Menunggu Antrian",
                  statusColor: const Color(0xFFFF8C00), // Orange
                  orderId: "#A1",
                ),
                const SizedBox(height: 12),
                _buildJobCard(
                  name: "Cantika",
                  date: "20 April 2026  22.30",
                  device: "Lenovo Legion 5",
                  serviceType: "Regular",
                  statusText: "Menunggu Dikirim",
                  statusColor: Colors.yellow.shade700,
                  orderId: "#A2",
                ),
                const SizedBox(height: 20), // Padding bawah space agar tidak tertutup FAB
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- WIDGET HEADER ---
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Placeholder Logo TeknisiKu kamu berbentuk huruf 'U' / 'L' modifikasi
        Row(
          children: [
            Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text(
                  "U",
                  style: TextStyle(
                    color: Color(0xFF020C1B),
                    fontSize: 22,
                  ),
                ),
              ),
            ),
          ],
        ),
        // Ikon Lonceng Notifikasi Aksen Orange
        Stack(
          children: [
            const Icon(Icons.notifications, color: Color(0xFFFF8C00), size: 28),
            Positioned(
              right: 3,
              top: 3,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
            )
          ],
        )
      ],
    );
  }

  // --- WIDGET STATISTICS GRID ---
  Widget _buildStatsGrid() {
    // Menggunakan GridView non-scrollable di dalam SingleChildScrollView agar performa mulus
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.6,
      crossAxisSpacing: 14,
      mainAxisSpacing: 14,
      children: [
        _buildStatCard("8", "Total", const Color(0xFF1E6AFB)),
        _buildStatCard("2", "Menunggu", const Color(0xFFFF8C00)),
        _buildStatCard("3", "Diproses", Colors.lightBlue),
        _buildStatCard("5", "Selesai", Colors.green),
      ],
    );
  }

  Widget _buildStatCard(String count, String label, Color accentColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            count,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: accentColor.withValues(alpha: 0.8),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGET SEARCH BAR ---
  Widget _buildSearchBar() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: const TextField(
        style: TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: "Cari toko disini atau toko disini",
          hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
          prefixIcon: Icon(Icons.search, color: Colors.grey, size: 20),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  // --- WIDGET FILTER TABS ---
  Widget _buildFilterTabs() {
    List<String> tabs = ["Semua", "Express", "Regular"];
    return Row(
      children: tabs.map((tab) {
        bool isSelected = _selectedFilter == tab;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedFilter = tab;
                });
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 38,
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF1E6AFB) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? Colors.transparent : Colors.white10,
                  ),
                ),
                child: Center(
                  child: Text(
                    tab,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.grey,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // --- WIDGET CARD ANTRIAN TUGAS TEKNISI ---
  Widget _buildJobCard({
    required String name,
    required String date,
    required String device,
    required String serviceType,
    required String statusText,
    required Color statusColor,
    required String orderId,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Lingkar Avatar Profil Pelanggan
          CircleAvatar(
            radius: 20,
            backgroundColor: Colors.white24,
            child: Icon(Icons.person, color: Colors.white.withValues(alpha: 0.6)),
          ),
          const SizedBox(width: 14),

          // Konten Informasi Tengah
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                ),
                Text(
                  date,
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                ),
                const SizedBox(height: 12),
                const Text(
                  "Jenis Perangkat",
                  style: TextStyle(color: Colors.grey, fontSize: 11),
                ),
                Text(
                  device,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 14),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Jenis Layanan",
                  style: TextStyle(color: Colors.grey, fontSize: 11),
                ),
                Text(
                  serviceType,
                  style: const TextStyle(color: Color(0xFFFF8C00), fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            ),
          ),

          // Sisi Kanan: Nomor ID dan Badge Status Pekerjaan
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                orderId,
                style: const TextStyle(color: Color(0xFFFF8C00), fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                "Detail",
                style: TextStyle(color: Color(0xFF1E6AFB), fontSize: 12, fontWeight: FontWeight.bold),
              )
            ],
          )
        ],
      ),
    );
  }
}