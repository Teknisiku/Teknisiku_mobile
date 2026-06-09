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
                  "Dashboard Teknisi",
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

                // 4. AKTIVITAS TERAKHIR / INFO TAMBAHAN (Opsional)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A192F),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.info_outline, color: Color(0xFFFF8C00), size: 40),
                      SizedBox(height: 12),
                      Text(
                        "Selamat datang kembali!",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "Gunakan navigasi di bawah untuk melihat antrian atau memindai QR transaksi.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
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
}