import 'package:flutter/material.dart';
import 'package:teknisiku/service/cabang_service.dart';

class CabangProdukDetailPage extends StatefulWidget {
  final Map<String, dynamic> produk;

  const CabangProdukDetailPage({super.key, required this.produk});

  @override
  State<CabangProdukDetailPage> createState() => _CabangProdukDetailPageState();
}

class _CabangProdukDetailPageState extends State<CabangProdukDetailPage> {
  final CabangService _cabangService = CabangService();
  late Future<Map<String, dynamic>?> _futureProduk;

  @override
  void initState() {
    super.initState();
    final idProduk = widget.produk['id_katalog_produk']?.toString();
    _futureProduk = idProduk == null
        ? Future.value(widget.produk)
        : _cabangService.getKatalogProdukDetail(idProduk);
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);

    return FutureBuilder<Map<String, dynamic>?>(
      future: _futureProduk,
      builder: (context, snapshot) {
        final produk = snapshot.data ?? widget.produk;

        return Scaffold(
          backgroundColor: primaryBg,
          body: Stack(
            children: [
              _buildContent(
                produk,
                snapshot.connectionState == ConnectionState.waiting,
              ),
              _buildTopBar(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContent(Map<String, dynamic> produk, bool isLoading) {
    const Color cardBg = Color(0xFF0A192F);
    const Color accentOrange = Color(0xFFFF8C00);
    const Color accentBlue = Color(0xFF1E6AFB);

    final String title = produk['nama_produk'] ?? 'Produk Tanpa Nama';
    final String price = produk['estimasi_harga']?.toString() ?? '0';
    final String deskripsi =
        produk['deskripsi'] ?? 'Tidak ada deskripsi produk.';
    final String stok = produk['stok']?.toString() ?? '0';
    final String status = produk['status_produk'] ?? 'Tersedia';
    final String garansi = produk['garansi'] ?? '-';
    final String? imageUrl = produk['gambar'];
    final String createdAt = _formatTanggal(produk['created_at']?.toString());

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildImageHeader(imageUrl, isLoading),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildBadge(status, accentOrange, isSolid: true),
                    const SizedBox(width: 8),
                    _buildBadge("Rp $price", Colors.white12),
                    const Spacer(),
                    _buildBadge(
                      "$stok Stok tersisa",
                      accentBlue,
                      isSolid: true,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      color: Colors.white54,
                      size: 14,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      createdAt,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  deskripsi,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: _buildInfoCard(
                        title: "Status Produk",
                        content: status,
                        color: cardBg,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: _buildInfoCard(
                        title: "Garansi Toko",
                        content: garansi,
                        color: accentOrange,
                        icon: Icons.verified_user,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    "Dengan ketentuan berlaku",
                    style: TextStyle(color: accentBlue, fontSize: 10),
                  ),
                ),
                const SizedBox(height: 32),
                const Text(
                  "Spesifikasi",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    deskripsi,
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 13,
                      height: 1.6,
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageHeader(String? imageUrl, bool isLoading) {
    const Color primaryBg = Color(0xFF020C1B);

    return Container(
      height: 350,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.grey, primaryBg],
        ),
      ),
      child: Center(
        child: isLoading
            ? const CircularProgressIndicator(color: Color(0xFFFF8C00))
            : imageUrl != null && imageUrl.isNotEmpty
            ? SizedBox.expand(
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.memory,
                      color: Colors.white24,
                      size: 80,
                    );
                  },
                ),
              )
            : const Icon(Icons.memory, color: Colors.white24, size: 80),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 10,
      left: 16,
      right: 16,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          CircleAvatar(
            backgroundColor: Colors.black45,
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          const Text(
            "Detail Produk",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const Icon(Icons.more_vert, color: Colors.white),
        ],
      ),
    );
  }

  Widget _buildBadge(String text, Color color, {bool isSolid = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isSolid ? color : Colors.transparent,
        border: isSolid ? null : Border.all(color: Colors.white24),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required String content,
    required Color color,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white70, fontSize: 9),
                ),
                Text(
                  content,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTanggal(String? value) {
    if (value == null || value.isEmpty) return "-";

    final date = DateTime.tryParse(value);
    if (date == null) return value;

    const months = [
      "Januari",
      "Februari",
      "Maret",
      "April",
      "Mei",
      "Juni",
      "Juli",
      "Agustus",
      "September",
      "Oktober",
      "November",
      "Desember",
    ];

    return "${date.day} ${months[date.month - 1]} ${date.year}";
  }
}
