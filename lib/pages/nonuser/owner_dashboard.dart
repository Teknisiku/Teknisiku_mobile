import 'package:flutter/material.dart';
import 'package:teknisiku/pages/nonuser/owner_pengaturan_pembayaran.dart';
import 'package:teknisiku/pages/nonuser/owner_pengaturan_antrian.dart';
import 'package:teknisiku/pages/nonuser/owner_jam_operasional_page.dart';
import 'package:teknisiku/service/owner_dashboard_service.dart';
import 'package:teknisiku/pages/nonuser/cabang_page_detail.dart';
import 'package:teknisiku/pages/nonuser/owner_teknisi_detail_page.dart';
import 'package:teknisiku/pages/nonuser/cabang_page.dart';
import 'package:teknisiku/pages/nonuser/owner_teknisi_page.dart';
import 'package:teknisiku/service/notification_service.dart';
import 'package:teknisiku/pages/user/notification_page.dart';

class OwnerDashboardPage extends StatefulWidget {
  const OwnerDashboardPage({super.key});

  @override
  State<OwnerDashboardPage> createState() => _OwnerDashboardPageState();
}

class _OwnerDashboardPageState extends State<OwnerDashboardPage> {
  final OwnerDashboardService _dashboardService = OwnerDashboardService();
  bool _isLoading = true;
  Map<String, dynamic> _dashboardData = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final data = await _dashboardService.getDashboardData();
    if (mounted) {
      setState(() {
        _dashboardData = data;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);
    const Color secondaryBg = Color(0xFF0A192F);
    const Color accentBlue = Color(0xFF1E6AFB);
    const Color accentOrange = Color(0xFFFF8C00);

    return Scaffold(
      backgroundColor: primaryBg,
      body: SafeArea(
        child: _isLoading 
            ? const Center(child: CircularProgressIndicator(color: accentBlue))
            : SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. HEADER
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Halo, Owner!",
                        style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        "Berikut ringkasan bisnis Anda hari ini",
                        style: TextStyle(color: Colors.white60, fontSize: 14),
                      ),
                    ],
                  ),
                  StreamBuilder<List<Map<String, dynamic>>>(
                    stream: NotificationService().getNotificationStream(),
                    builder: (context, snapshot) {
                      final hasNotifications = snapshot.hasData && snapshot.data!.isNotEmpty;
                      final unreadCount = hasNotifications 
                          ? snapshot.data!.where((n) => n['is_read'] != true).length 
                          : 0;

                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const NotificationPage()),
                          );
                        },
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: secondaryBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white10),
                              ),
                              child: Icon(
                                unreadCount > 0 
                                    ? Icons.notifications_active_rounded 
                                    : Icons.notifications_none_rounded,
                                color: accentOrange,
                              ),
                            ),
                            if (unreadCount > 0)
                              Positioned(
                                right: -4,
                                top: -4,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 16,
                                    minHeight: 16,
                                  ),
                                  child: Text(
                                    '$unreadCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  )
                ],
              ),
              const SizedBox(height: 24),

              // 2. STATS OVERVIEW (Dummy)
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                childAspectRatio: 1.5,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                children: [
                  _buildStatCard(_dashboardData['total_cabang']?.toString() ?? "0", "Total Cabang", accentBlue),
                  _buildStatCard(_dashboardData['total_teknisi']?.toString() ?? "0", "Total Teknisi", Colors.green),
                  _buildStatCard(_dashboardData['total_produk']?.toString() ?? "0", "Total Produk", accentOrange),
                  _buildStatCard(_dashboardData['total_jasa']?.toString() ?? "0", "Total Jasa", Colors.purpleAccent),
                ],
              ),
              const SizedBox(height: 24),

              // 2b. PAYMENT SETTINGS QUICK ACCESS
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const OwnerPengaturanPembayaranPage())),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: secondaryBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: accentOrange.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                              child: const Icon(Icons.payments_rounded, color: accentOrange, size: 20),
                            ),
                            const SizedBox(height: 12),
                            const Text("Metode Bayar", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                            const Text("Cash, QRIS, VA", style: TextStyle(color: Colors.white54, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const OwnerPengaturanAntrianPage())),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: secondaryBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: accentBlue.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                              child: const Icon(Icons.line_style_rounded, color: accentBlue, size: 20),
                            ),
                            const SizedBox(height: 12),
                            const Text("Tipe Antrian", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                            const Text("Regular & Express", style: TextStyle(color: Colors.white54, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // 2c. JAM OPERASIONAL QUICK ACCESS
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const OwnerJamOperasionalPage())),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: secondaryBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                              child: const Icon(Icons.access_time_rounded, color: Colors.green, size: 20),
                            ),
                            const SizedBox(height: 12),
                            const Text("Jam Operasional", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                            const Text("Senin - Minggu", style: TextStyle(color: Colors.white54, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                ],
              ),

              const SizedBox(height: 32),

              // 3. CABANG TERAKHIR
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Cabang Terdaftar", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const CabangPage()),
                      );
                    },
                    child: const Text("Lihat Semua", style: TextStyle(color: accentBlue, fontSize: 13)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_dashboardData['cabang_list'] != null && 
                  (_dashboardData['cabang_list'] as List).where((c) => c['status_approval']?.toString().toLowerCase() != 'banned').isNotEmpty)
                ...(_dashboardData['cabang_list'] as List).where((c) => c['status_approval']?.toString().toLowerCase() != 'banned').take(3).map((cabang) {
                  return _buildListCard(
                    title: cabang['nama_cabang']?.toString() ?? "Cabang",
                    subtitle: cabang['alamat_lengkap']?.toString() ?? "-",
                    icon: Icons.store_rounded,
                    color: accentBlue,
                    statusApproval: (cabang['status_toko'] == true) ? 'AKTIF' : 'TIDAK AKTIF',
                    imageUrl: cabang['gambar']?.toString(),
                    rating: cabang['rating']?.toString(),
                    reviewCount: cabang['review_count']?.toString(),
                    teknisiCount: cabang['teknisi_aktif_count']?.toString(),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CabangPageDetail(
                            idCabang: (cabang['id_cabang'] ?? cabang['id']).toString(),
                          ),
                        ),
                      );
                    },
                  );
                })
              else
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text("Belum ada cabang", style: TextStyle(color: Colors.white54)),
                ),

              const SizedBox(height: 24),

              // 4. DAFTAR TEKNISI SINGKAT
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Teknisi", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const OwnerTeknisiPage()),
                      );
                    },
                    child: const Text("Lihat Semua", style: TextStyle(color: accentBlue, fontSize: 13)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_dashboardData['teknisi_list'] != null && (_dashboardData['teknisi_list'] as List).isNotEmpty)
                ...(_dashboardData['teknisi_list'] as List).take(3).map((teknisi) {
                  String nama = "Teknisi";
                  String noTelp = "-";
                  String? imageUrl;
                  if (teknisi['pengguna'] != null) {
                     nama = teknisi['pengguna']['nama'] ?? "Teknisi";
                     noTelp = teknisi['pengguna']['no_telp'] ?? "-";
                     imageUrl = teknisi['pengguna']['gambar_profile'];
                  }
                  String deskripsi = teknisi['deskripsi']?.toString() ?? "-";
                  bool isPending = teknisi['status_aktif'] == null;
                  bool statusAktif = teknisi['status_aktif'] == true;
                  String displayStatus = isPending ? 'PENGAJUAN' : (statusAktif ? 'AKTIF' : 'NON AKTIF');
                  
                  return _buildListCard(
                    title: nama,
                    subtitle: '$noTelp • $deskripsi',
                    icon: Icons.person_rounded,
                    color: Colors.green,
                    imageUrl: imageUrl,
                    statusApproval: displayStatus,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => OwnerTeknisiDetailPage(teknisi: teknisi),
                        ),
                      );
                    },
                  );
                })
              else
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text("Belum ada teknisi", style: TextStyle(color: Colors.white54)),
                ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String count, String label, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(count, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: color.withOpacity(0.8), fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildListCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    String? statusApproval,
    bool? statusToko,
    String? imageUrl,
    String? rating,
    String? reviewCount,
    String? teknisiCount,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl != null && imageUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                imageUrl,
                width: 75,
                height: 75,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 75,
                  height: 75,
                  decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: color, size: 30),
                ),
              ),
            )
          else
            Container(
              width: 75,
              height: 75,
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 30),
            ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (statusApproval != null || statusToko != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        if (statusApproval != null) ...[
                          _buildBadge(
                            text: statusApproval.toUpperCase(),
                            color: (statusApproval.toLowerCase() == 'aktif' || statusApproval.toLowerCase() == 'disetujui') ? Colors.green
                                 : (statusApproval.toLowerCase() == 'pending' || statusApproval.toLowerCase() == 'pengajuan') ? Colors.orange
                                 : Colors.red,
                          ),
                          if (statusToko != null) const SizedBox(width: 6),
                        ],
                        if (statusToko != null)
                          _buildBadge(
                            text: statusToko ? 'BUKA' : 'TUTUP',
                            color: statusToko ? Colors.blueAccent : Colors.grey,
                          ),
                      ],
                    ),
                  ),
                Text(
                  title, 
                  maxLines: 1, 
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle, 
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white54, fontSize: 12)
                ),
                if ((rating != null && reviewCount != null) || teknisiCount != null) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (rating != null && reviewCount != null) ...[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, color: Color(0xFFFF8C00), size: 14),
                            const SizedBox(width: 4),
                            Text("$rating ($reviewCount Review)", style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ],
                      if (teknisiCount != null) ...[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.people_alt_rounded, color: Colors.green, size: 14),
                            const SizedBox(width: 4),
                            Text("$teknisiCount Teknisi Aktif", style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right_rounded, color: Colors.white24),
        ],
      ),
    ));
  }

  Widget _buildBadge({required String text, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
