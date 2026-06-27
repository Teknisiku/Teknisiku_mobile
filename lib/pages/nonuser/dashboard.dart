import 'package:flutter/material.dart';

import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/teknisi_service.dart';

class NonUserDashboardPage extends StatefulWidget {
  const NonUserDashboardPage({super.key});

  @override
  State<NonUserDashboardPage> createState() => _NonUserDashboardPageState();
}

class _NonUserDashboardPageState extends State<NonUserDashboardPage> with AutomaticKeepAliveClientMixin {
  String _selectedFilter = "Semua";
  bool _isLoading = true;
  bool _isAktif = true;
  String _namaCabang = "-";
  String _jamOperasionalHariIni = "-";

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _fetchTeknisiStatus();
  }

  Future<void> _fetchTeknisiStatus() async {
    final userId = AuthService.currentUserProfile?['id_user'];
    if (userId != null) {
      final TeknisiService teknisiService = TeknisiService();
      final data = await teknisiService.getDetailTeknisi(userId.toString());
      if (mounted) {
        setState(() {
          if (data != null) {
            if (data.containsKey('status_aktif')) {
              _isAktif = data['status_aktif'] == true;
            }
            final cabangData = data['_cabang'];
            if (cabangData != null && cabangData['nama_cabang'] != null) {
              _namaCabang = cabangData['nama_cabang'].toString();
            }
            final List<dynamic>? jamList = data['jam_operasional_list'];
            if (jamList != null && jamList.isNotEmpty) {
               final currentDayName = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'][DateTime.now().weekday - 1];
               dynamic todayJam;
               for (var element in jamList) {
                 if ((element['hari'] ?? '').toString().toLowerCase() == currentDayName.toLowerCase()) {
                   todayJam = element;
                   break;
                 }
               }
               
               if (todayJam != null) {
                  final bool isLibur = todayJam['is_libur'] == true;
                  if (isLibur) {
                     _jamOperasionalHariIni = "Tutup (Libur)";
                  } else {
                     final buka = todayJam['jam_buka']?.toString().substring(0, 5) ?? todayJam['buka']?.toString().substring(0, 5) ?? '08:00';
                     final tutup = todayJam['jam_tutup']?.toString().substring(0, 5) ?? todayJam['tutup']?.toString().substring(0, 5) ?? '17:00';
                     _jamOperasionalHariIni = "$buka - $tutup";
                  }
               } else {
                  _jamOperasionalHariIni = data['jam_operasional_formatted'] ?? "-";
               }
            } else {
              _jamOperasionalHariIni = data['jam_operasional_formatted'] ?? "-";
            }
          }
          _isLoading = false;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B), // Deep Blue Background
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFFFF8C00),
          backgroundColor: const Color(0xFF0A192F),
          onRefresh: _fetchTeknisiStatus,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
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

                if (!_isLoading && !_isAktif)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withOpacity(0.15),
                      border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "Status Akun: NONAKTIF\nAnda tidak dapat mengambil atau memproses pesanan.",
                            style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (_isLoading)
                  Container(
                    margin: const EdgeInsets.only(bottom: 24),
                    height: 90,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E6AFB).withOpacity(0.05),
                      border: Border.all(color: const Color(0xFF1E6AFB).withOpacity(0.1)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Color(0xFF1E6AFB),
                          strokeWidth: 2.5,
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    margin: const EdgeInsets.only(bottom: 24),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E6AFB).withOpacity(0.1),
                      border: Border.all(color: const Color(0xFF1E6AFB).withOpacity(0.3)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E6AFB).withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.storefront_rounded, color: Color(0xFF1E6AFB), size: 24),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Cabang: $_namaCabang",
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.access_time_rounded, color: Color(0xFFFF8C00), size: 14),
                                  const SizedBox(width: 4),
                                  Text(
                                    "Hari ini: $_jamOperasionalHariIni",
                                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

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