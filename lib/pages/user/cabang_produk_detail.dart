import 'package:flutter/material.dart';
import 'package:teknisiku/service/cabang_service.dart';
import 'package:teknisiku/service/katalog_produk_detail_service.dart';

class CabangProdukDetailPage extends StatefulWidget {
  final Map<String, dynamic> produk;

  const CabangProdukDetailPage({super.key, required this.produk});

  @override
  State<CabangProdukDetailPage> createState() => _CabangProdukDetailPageState();
}

class _CabangProdukDetailPageState extends State<CabangProdukDetailPage> {
  final CabangService _cabangService = CabangService();
  final KatalogProdukDetailService _detailService = KatalogProdukDetailService();
  
  late Future<Map<String, dynamic>?> _futureProduk;
  List<Map<String, dynamic>> _transaksiList = [];
  bool _loadingReviews = true;

  Map<String, dynamic>? _produk;
  List<String> _gambarList = [];
  List<Map<String, dynamic>> _reviews = [];
  int _totalTerjual = 0;
  int _currentPage = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final idProduk = widget.produk['id_katalog_produk']?.toString();
    _futureProduk = idProduk == null
        ? Future.value(widget.produk)
    
    if (idProduk != null) {
      _loadReviews(idProduk);
    } else {
      _loadingReviews = false;
    }
  }

  Future<void> _loadReviews(String idProduk) async {
    try {
      final list = await _detailService.getTransaksiProduk(idProduk);
      if (mounted) {
        setState(() {
          _transaksiList = list;
          _loadingReviews = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingReviews = false);
      }
    }
    if (idProduk == null) {
      setState(() => _isLoading = false);
    }

    final results = await Future.wait([
      _cabangService.getKatalogProdukDetail(idProduk),
      _detailService.getGambarProduk(idProduk),
      _detailService.getTotalTerjual(idProduk),
      _detailService.getTransaksiProduk(idProduk),
    ]);

    if (!mounted) return;

    setState(() {
      final rawProduk = results[0] as Map<String, dynamic>? ?? widget.produk;
      _produk = rawProduk;

      final gambar = results[1] as List<String>;
      final subGambar = (rawProduk['sub_gambar'] as List<dynamic>?)?.cast<String>() ?? [];
      _gambarList = gambar.isNotEmpty ? gambar : subGambar;

      final gambarUtama = rawProduk['gambar']?.toString();
      if (_gambarList.isEmpty && gambarUtama != null && gambarUtama.isNotEmpty) {
        _gambarList = [gambarUtama];
      }

      _totalTerjual = results[2] as int;

      final rawTransaksi = results[3] as List<Map<String, dynamic>>;
      _reviews = rawTransaksi
          .where((dt) => dt['transaksi'] is Map)
          .map((dt) => Map<String, dynamic>.from(dt['transaksi'] as Map))
          .where((t) => t['skor_review'] != null)
          .toList();

      _isLoading = false;
    });
  }

  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);

    return Scaffold(
      backgroundColor: primaryBg,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00)))
          : Stack(
              children: [
                _buildContent(),
                _buildTopBar(context), // Sticky Top bar dengan pelindung gradient
              ],
            ),
    );
  }

  Widget _buildContent() {
    const Color cardBg = Color(0xFF0A192F);
    const Color accentOrange = Color(0xFFFF8C00);
    const Color accentBlue = Color(0xFF1E6AFB);

    final produk = _produk!;
    final String title = produk['nama_produk'] ?? 'Produk Tanpa Nama';
    final String price = _formatHarga(produk['estimasi_harga']);
    final String deskripsi = produk['deskripsi'] ?? 'Tidak ada deskripsi produk.';
    final String stok = produk['stok']?.toString() ?? '0';
    final String garansi = produk['garansi'] ?? '-';
    final String spesifikasi = produk['spesifikasi']?.toString() ?? '';
    final String createdAt = _formatTanggal(produk['created_at']?.toString());
    final int stokInt = int.tryParse(stok) ?? 0;
    final bool isTersedia = stokInt > 0;

    final List<Map<String, dynamic>> _onlyReviewsList = _transaksiList.where((item) {
      final transaksi = item['transaksi'] as Map?;
      if (transaksi == null) return false;
      final skor = int.tryParse(transaksi['skor_review']?.toString() ?? '0') ?? 0;
      return skor > 0;
    }).toList();

    double _avgRating = 0;
    if (_onlyReviewsList.isNotEmpty) {
      double sum = 0;
      for (var r in _onlyReviewsList) {
        final t = r['transaksi'] as Map;
        sum += int.tryParse(t['skor_review']?.toString() ?? '0') ?? 0;
      }
      _avgRating = sum / _onlyReviewsList.length;
    }
    final String _avgRatingDisplay = _avgRating.toStringAsFixed(1);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── IMAGE CAROUSEL ──────────────────────────────────────────────
          _buildImageCarousel(),

          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Badges ──────────────────────────────────────────────
                Row(
                  children: [
                    _buildBadge(
                      isTersedia ? 'Tersedia' : 'Habis',
                      isTersedia ? Colors.green : Colors.red,
                      isSolid: true,
                    ),
                    const Spacer(),
                    _buildBadge('$stok Stok tersisa', accentBlue, isSolid: true),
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
                Row(
                  children: [
                    const Icon(Icons.calendar_today, color: Colors.white54, size: 14),
                    const SizedBox(width: 8),
                    Text(createdAt, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 12),

                // ── Price (Tanpa kontainer & dengan format titik) ───────
                Text(
                  'Rp $price',
                  style: const TextStyle(
                    color: accentOrange,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

                // ── Description ─────────────────────────────────────────
                Text(
                  deskripsi,
                  style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 24),

                // ── Info Cards ──────────────────────────────────────────
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: _buildInfoCard(
                        title: 'Total Terjual',
                        content: '$_totalTerjual',
                        color: cardBg,
                        icon: Icons.local_mall_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: _buildInfoCard(
                        title: 'Garansi Toko',
                        content: garansi,
                        color: accentOrange,
                        icon: Icons.verified_user,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ── Spesifikasi ─────────────────────────────────────────
                if (spesifikasi.isNotEmpty) ...[
                  const Text(
                    'Spesifikasi',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      spesifikasi,
                      style: const TextStyle(color: Colors.white54, fontSize: 13, height: 1.6),
                    ),
                  ),
                ),
                const SizedBox(height: 40),

                // ── Ulasan Section ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Ulasan Produk",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (_onlyReviewsList.isNotEmpty)
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, color: accentOrange, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            _avgRatingDisplay,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "(${_onlyReviewsList.length})",
                            style: const TextStyle(color: Colors.white38, fontSize: 12),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                _loadingReviews
                    ? const Center(child: CircularProgressIndicator(color: accentOrange))
                    : _onlyReviewsList.isEmpty
                        ? Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Center(
                              child: Text(
                                "Belum ada ulasan untuk produk ini",
                                style: TextStyle(color: Colors.white38),
                              ),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _onlyReviewsList.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final item = _onlyReviewsList[index];
                              return _buildReviewCard(item, accentOrange);
                            },
                          ),
                ],

                // ── Reviews ─────────────────────────────────────────────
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

  Widget _buildReviewCard(Map<String, dynamic> item, Color accentOrange) {
    final transaksi = item['transaksi'] as Map<String, dynamic>? ?? {};
    final pengguna = transaksi['pengguna'] as Map?;
    final namaUser = pengguna?['nama']?.toString() ?? 'Pengguna';
    final fotoUser = pengguna?['gambar_profile']?.toString() ?? '';
    final skor = int.tryParse(transaksi['skor_review']?.toString() ?? '0') ?? 0;
    final komentar = transaksi['komentar_review']?.toString() ?? '';
    final gambarReview = transaksi['gambar_review']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.black45,
                backgroundImage: fotoUser.isNotEmpty ? NetworkImage(fotoUser) : null,
                child: fotoUser.isEmpty ? const Icon(Icons.person, color: Colors.white38, size: 20) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  namaUser,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (i) {
                  return Icon(
                    i < skor ? Icons.star : Icons.star_border,
                    color: accentOrange,
                    size: 16,
                  );
                }),
              ),
            ],
          ),
          if (komentar.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              komentar,
              style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
            ),
          ],
          if (gambarReview.isNotEmpty) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                gambarReview,
                height: 100,
                width: 100,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildImageHeader(String? imageUrl, bool isLoading) {
    const Color primaryBg = Color(0xFF020C1B);

    return Container(
  // ═════════════════════════════════════════════════════════════════════════
  // IMAGE CAROUSEL
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildImageCarousel() {
    return SizedBox(
      height: 350,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: _gambarList.length > 1 ? _gambarList.length : 1,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (context, index) {
              final url = _gambarList.isNotEmpty ? _gambarList[index] : '';
              return Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF0A192F),
                  image: url.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(url),
                          fit: BoxFit.cover,
                          onError: (_, __) {},
                        )
                      : null,
                ),
                child: url.isEmpty
                    ? const Center(
                        child: Icon(Icons.memory, color: Colors.white24, size: 80),
                      )
                    : null,
              );
            },
          ),
          // Dot indicator di bagian bawah
          if (_gambarList.length > 1)
            Positioned(
              left: 20,
              bottom: 20,
              child: Row(
                children: List.generate(_gambarList.length, (i) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 6),
                    width: _currentPage == i ? 20 : 8,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _currentPage == i ? const Color(0xFFFF8C00) : Colors.white38,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // REVIEW HEADER
  // ═════════════════════════════════════════════════════════════════════════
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
          'Ulasan Produk',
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

  // ═════════════════════════════════════════════════════════════════════════
  // REVIEW CARD
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildReviewCard(Map<String, dynamic> review, Color accentOrange) {
    final skor = int.tryParse(review['skor_review'].toString()) ?? 0;
    final komentar = review['komentar_review']?.toString() ?? '';
    final gambar = review['gambar_review']?.toString() ?? '';
    final namaUser = review['pengguna']?['nama']?.toString() ?? 'Pengguna';
    final fotoUser = review['pengguna']?['gambar_profile']?.toString() ?? '';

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

  // ═════════════════════════════════════════════════════════════════════════
  // STICKY TOP BAR WITH GRADIENT PROTECTOR
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildTopBar(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        // Padding atas dinamis mengikuti status bar + space tambahan agar seimbang
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 10,
          bottom: 20,
          left: 16,
          right: 16,
        ),
        // Gradient pelindung: Menjaga tombol/teks tetap terbaca jelas saat di-scroll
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
              'Detail Produk',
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
    // Hapus karakter non-digit jika ada
    String valStr = value.toString().replaceAll(RegExp(r'\D'), '');
    if (valStr.isEmpty) return '0';

    final parsed = int.tryParse(valStr);
    if (parsed == null) return valStr;

    // Tambah format titik tiap kelipatan 3 digit dari belakang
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