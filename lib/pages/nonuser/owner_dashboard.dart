import 'package:flutter/material.dart';
import 'package:teknisiku/pages/nonuser/owner_pengaturan_pembayaran.dart';
import 'package:teknisiku/pages/nonuser/owner_pengaturan_antrian.dart';
import 'package:teknisiku/pages/nonuser/owner_jam_operasional_page.dart';

class OwnerDashboardPage extends StatefulWidget {
  const OwnerDashboardPage({super.key});

  @override
  State<OwnerDashboardPage> createState() => _OwnerDashboardPageState();
}

class _OwnerDashboardPageState extends State<OwnerDashboardPage> {
  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);
    const Color secondaryBg = Color(0xFF0A192F);
    const Color accentBlue = Color(0xFF1E6AFB);
    const Color accentOrange = Color(0xFFFF8C00);

    return Scaffold(
      backgroundColor: primaryBg,
      body: SafeArea(
        child: SingleChildScrollView(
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
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: secondaryBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
                    child: const Icon(Icons.notifications_none_rounded, color: accentOrange),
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
                  _buildStatCard("3", "Total Cabang", accentBlue),
                  _buildStatCard("12", "Total Teknisi", Colors.green),
                  _buildStatCard("45", "Total Produk", accentOrange),
                  _buildStatCard("28", "Total Jasa", Colors.purpleAccent),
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
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Cabang Terdaftar", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  Text("Lihat Semua", style: TextStyle(color: accentBlue, fontSize: 13)),
                ],
              ),
              const SizedBox(height: 16),
              _buildListCard(
                title: "TeknisiKu Cabang Batam",
                subtitle: "Pusat • Batam Center",
                icon: Icons.store_rounded,
                color: accentBlue,
              ),
              _buildListCard(
                title: "TeknisiKu Cabang Sekupang",
                subtitle: "Reguler • Sekupang",
                icon: Icons.store_rounded,
                color: Colors.grey,
              ),

              const SizedBox(height: 24),

              // 4. DAFTAR TEKNISI SINGKAT
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Teknisi Aktif", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  Text("Lihat Semua", style: TextStyle(color: accentBlue, fontSize: 13)),
                ],
              ),
              const SizedBox(height: 16),
              _buildListCard(
                title: "Ahmad Teknisi",
                subtitle: "Spesialis Laptop • Cabang Batam",
                icon: Icons.person_rounded,
                color: Colors.green,
              ),
              _buildListCard(
                title: "Siti Rahma",
                subtitle: "Spesialis HP • Cabang Sekupang",
                icon: Icons.person_rounded,
                color: Colors.green,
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

  Widget _buildListCard({required String title, required String subtitle, required IconData icon, required Color color}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Colors.white24),
        ],
      ),
    );
  }
}
