import 'package:flutter/material.dart';

class CabangJasaDetailPage extends StatelessWidget {
  final Map<String, dynamic> jasa;

  const CabangJasaDetailPage({super.key, required this.jasa});

  @override
  Widget build(BuildContext context) {
    // Warna tema sesuai branding TeknisiKu
    const Color primaryBg = Color(0xFF020C1B);
    const Color cardBg = Color(0xFF0A192F);
    const Color accentOrange = Color(0xFFFF8C00);

    final String title = jasa['nama_layanan'] ?? 'Layanan Tanpa Nama';
    final String price = jasa['estimasi_harga']?.toString() ?? '0';
    final String deskripsi = jasa['deskripsi'] ?? 'Tidak ada deskripsi layanan.';
    final bool isRecommended = jasa['status_jasa'] == 'rekomendasi';
    final String? imageUrl = jasa['gambar'];

    return Scaffold(
      backgroundColor: primaryBg,
      body: Stack(
        children: [
          // 1. KONTEN UTAMA
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildImageHeader(imageUrl),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isRecommended) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: accentOrange.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: accentOrange.withOpacity(0.5)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.auto_awesome, color: accentOrange, size: 14),
                              SizedBox(width: 6),
                              Text("Layanan Rekomendasi", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Text(
                        title,
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          ...List.generate(5, (index) => Icon(index < 4 ? Icons.star : Icons.star_half, color: accentOrange, size: 20)),
                          const SizedBox(width: 8),
                          const Text("4.8", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(width: 4),
                          const Text("(Dummy Review)", style: TextStyle(color: Colors.white38, fontSize: 14)),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        "Deskripsi Layanan",
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          deskripsi,
                          style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.6),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        "Ketentuan Layanan",
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      _buildBulletPoint("Harga dapat berubah tergantung tingkat kerusakan."),
                      _buildBulletPoint("Estimasi pengerjaan 1-3 hari kerja."),
                      _buildBulletPoint("Garansi layanan selama 30 hari."),
                      const SizedBox(height: 100), // Space for bottom button
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 2. TOMBOL BACK MELAYANG
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 16,
            child: CircleAvatar(
              backgroundColor: Colors.black45,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),

          // 3. STICKY BOTTOM BUTTON
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 25),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, primaryBg.withOpacity(0.95)],
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: () {
                    // Logika pesan jasa
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentOrange,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 5,
                  ),
                  child: Text(
                    "Pesan Jasa | Rp $price",
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageHeader(String? imageUrl) {
    return Container(
      height: 300,
      width: double.infinity,
      decoration: BoxDecoration(
        image: DecorationImage(
          image: NetworkImage(imageUrl ?? 'https://images.unsplash.com/photo-1597733336794-12d05021d510?q=80&w=800'),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, const Color(0xFF020C1B).withOpacity(0.8)],
          ),
        ),
      ),
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle, color: Color(0xFFFF8C00), size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
