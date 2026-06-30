import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:teknisiku/service/cabangdetail_service.dart';

class CabangJasaDetailPage extends StatefulWidget {
  final Map<String, dynamic> jasa;
  final String? idCabang;

  const CabangJasaDetailPage({
    super.key,
    required this.jasa,
    this.idCabang,
  });

  @override
  State<CabangJasaDetailPage> createState() => _CabangJasaDetailPageState();
}

class _CabangJasaDetailPageState extends State<CabangJasaDetailPage> {
  final CabangDetailService _detailService = CabangDetailService();
  List<Map<String, dynamic>> _reviews = [];
  bool _isLoading = true;
  double? _averagePrice;

  @override
  void initState() {
    super.initState();
    _loadReviews();
    _loadAveragePrice();
  }

  Future<void> _loadAveragePrice() async {
    final idCabang = widget.idCabang;
    final idKatalogJasa = widget.jasa['id_katalog_jasa'];
    if (idCabang == null || idKatalogJasa == null) return;

    final avg = await _detailService.getAveragePrice(idCabang, idKatalogJasa);
    if (avg != null && mounted) {
      setState(() {
        _averagePrice = avg;
      });
    }
  }

  Future<void> _loadReviews() async {
    final idCabang = widget.idCabang;
    if (idCabang == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final detail = await _detailService.getDetailCabang(idCabang);
      if (detail == null || !mounted) return;

      final rawReviews = detail['reviews'] as List<dynamic>? ?? [];
      final namaLayanan = (widget.jasa['nama_layanan'] ?? '').toString();

      setState(() {
        _reviews = rawReviews
            .whereType<Map>()
            .map((r) => Map<String, dynamic>.from(r))
            .where((r) {
              final layanan = r['layanan'] as List<dynamic>? ?? [];
              return layanan.any((l) => l.toString() == namaLayanan);
            })
            .toList();
      });
    } catch (_) {}

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00)))
          : Stack(
              children: [
                _buildContent(),
                _buildTopBar(context),
              ],
            ),
    );
  }

  Widget _buildContent() {
    const Color cardBg = Color(0xFF0A192F);
    const Color accentOrange = Color(0xFFFF8C00);

    final jasa = widget.jasa;
    final String title = jasa['nama_layanan'] ?? 'Layanan Tanpa Nama';
    final String price = _formatHarga(jasa['estimasi_harga']);
    final String deskripsi = jasa['deskripsi'] ?? 'Tidak ada deskripsi layanan.';
    final String garansi = jasa['garansi'] ?? '-';
    final String? imageUrl = jasa['gambar'] ?? jasa['gambar_jasa'];
    final bool isRecommended = jasa['status_jasa'] == 'rekomendasi';
    
    // Mengambil data tanggal pembuatan
    final String createdAt = _formatTanggal(jasa['created_at']?.toString());

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildImageCarousel(imageUrl),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildBadge(
                      isRecommended ? 'Rekomendasi' : 'Aktif',
                      isRecommended ? accentOrange : Colors.green,
                      isSolid: true,
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // ── Title ───────────────────────────────────────────────
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),

                // ── Tanggal Pembuatan (Menggantikan Rating & Ulasan) ────
                Row(
                  children: [
                    const Icon(Icons.calendar_today, color: Colors.white54, size: 14),
                    const SizedBox(width: 8),
                    Text(createdAt, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 12),

                // ── Price ───────────────────────────────────────────────
                Text(
                  'Rp $price',
                  style: const TextStyle(
                    color: accentOrange,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_averagePrice != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.white54, size: 14),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Harga rata-rata pengerjaan di cabang ini: Rp ${_formatHarga(_averagePrice)}',
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),

                Text(
                  deskripsi,
                  style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 24),

                Row(
                  children: [
                    Expanded(
                      child: _buildInfoCard(
                        title: 'Status Layanan',
                        content: isRecommended ? 'Rekomendasi' : 'Aktif',
                        color: cardBg,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildInfoCard(
                        title: 'Garansi Layanan',
                        content: garansi,
                        color: accentOrange,
                        icon: Icons.verified_user,
                      ),
                    ),
                  ],
                ),

                if (_reviews.isNotEmpty) ...[
                  const SizedBox(height: 32),
                  _buildReviewHeader(),
                  const SizedBox(height: 16),
                  ..._reviews.map((r) => _buildReviewCard(r, accentOrange)),
                ],

                const SizedBox(height: 100),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageCarousel(String? imageUrl) {
    return SizedBox(
      height: 350,
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFF0A192F),
              image: imageUrl != null && imageUrl.isNotEmpty
                  ? DecorationImage(
                      image: NetworkImage(imageUrl),
                      fit: BoxFit.cover,
                      onError: (_, __) {},
                    )
                  : null,
            ),
            child: imageUrl == null || imageUrl.isEmpty
                ? const Center(
                    child: Icon(Icons.build_circle_outlined, color: Colors.white24, size: 80),
                  )
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildReviewHeader() {
    final total = _reviews.length;
    double avg = 0;
    int sum = 0;
    for (var r in _reviews) {
      sum += int.tryParse(r['skor_review'].toString()) ?? 0;
    }
    avg = total > 0 ? sum / total : 0;

    return Row(
      children: [
        const Text(
          'Ulasan Layanan',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const Spacer(),
        const Icon(Icons.star_rounded, color: Color(0xFFFF8C00), size: 18),
        const SizedBox(width: 4),
        Text(
          avg.toStringAsFixed(1),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(width: 4),
        Text(
          '($total)',
          style: const TextStyle(color: Colors.white38, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildReviewCard(Map<String, dynamic> review, Color accentOrange) {
    final skor = int.tryParse(review['skor_review'].toString()) ?? 0;
    final komentar = review['comment']?.toString() ?? '';
    final gambar = review['gambar_review']?.toString() ?? '';
    final namaUser = review['user']?.toString() ?? 'Pengguna';
    final fotoUser = review['gambar_profile']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundImage: fotoUser.isNotEmpty ? NetworkImage(fotoUser) : null,
                child: fotoUser.isEmpty
                    ? const Icon(Icons.person, color: Colors.white38, size: 18)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  namaUser,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (i) {
                  return Icon(
                    i < skor ? Icons.star : Icons.star_border,
                    color: accentOrange,
                    size: 14,
                  );
                }),
              ),
            ],
          ),
          if (komentar.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              komentar,
              style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.5),
            ),
          ],
          if (gambar.isNotEmpty) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  gambar,
                  height: 100,
                  width: 100,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 10,
          bottom: 20,
          left: 16,
          right: 16,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              primaryBg.withOpacity(0.95),
              primaryBg.withOpacity(0.7),
              Colors.transparent,
            ],
            stops: const [0.0, 0.6, 1.0],
          ),
        ),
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
              'Detail Layanan',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const Opacity(
              opacity: 0,
              child: CircleAvatar(
                backgroundColor: Colors.black45,
                child: Icon(Icons.more_vert, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // HELPERS
  // ═════════════════════════════════════════════════════════════════════════
  String _formatHarga(dynamic value) {
    if (value == null) return '0';
    double valDouble = 0.0;
    if (value is num) {
      valDouble = value.toDouble();
    } else {
      valDouble = double.tryParse(value.toString()) ?? 0.0;
    }
    int parsed = valDouble.round();
    String str = parsed.toString();
    String result = '';
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      result = str[i] + result;
      count++;
      if (count % 3 == 0 && i != 0) {
        result = '.$result';
      }
    }
    return result;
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
        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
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
                Text(title, style: const TextStyle(color: Colors.white70, fontSize: 9)),
                Text(
                  content,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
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

  // Ditambahkan helper format tanggal agar data ISO string terformat rapi
  String _formatTanggal(String? value) {
    if (value == null || value.isEmpty) return '-';
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}