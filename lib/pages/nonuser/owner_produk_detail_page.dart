import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:teknisiku/models/katalog_produk_model.dart';
import 'package:teknisiku/service/katalog_produk_service.dart';
import 'package:teknisiku/service/katalog_produk_detail_service.dart';
import 'package:teknisiku/service/cabangdetail_service.dart';
import 'package:teknisiku/pages/nonuser/owner_produk_edit_page.dart';

class OwnerProdukDetailPage extends StatefulWidget {
  final KatalogProdukModel produk;
  final KatalogProdukService service;
  final String idCabang;
  final List<String> semuaIdCabang;
  final VoidCallback? onRefresh;

  const OwnerProdukDetailPage({
    super.key,
    required this.produk,
    required this.service,
    required this.idCabang,
    required this.semuaIdCabang,
    this.onRefresh,
  });

  @override
  State<OwnerProdukDetailPage> createState() =>
      _OwnerProdukDetailPageState();
}

class _OwnerProdukDetailPageState extends State<OwnerProdukDetailPage> {
  final KatalogProdukDetailService _detailService =
      KatalogProdukDetailService();
  final CabangDetailService _cabangDetailService = CabangDetailService();

  late KatalogProdukModel _produkLokal;
  List<String> _gambarList = [];
  int _totalTerjual = 0;
  List<Map<String, dynamic>> _reviews = [];
  bool _loadingData = true;
  bool _updatingStatus = false;
  late bool _isAktif;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _produkLokal = widget.produk;
    _isAktif = _produkLokal.statusProduk.toLowerCase() == 'aktif';
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    if (!mounted) return;
    setState(() => _loadingData = true);

    // ── FIX UTAMA: Bangun gambar list dari subGambar model ──────────
    // Backend Express sudah return sub_gambar di response GET /katalog-produk
    // Jadi kita PRIORITASKAN data dari model, bukan query Supabase langsung
    final Set<String> semuaGambarSet = {};

    // 1. Gambar utama selalu pertama
    if (_produkLokal.gambar.isNotEmpty) {
      semuaGambarSet.add(_produkLokal.gambar);
    }

    // 2. Tambah sub_gambar dari model (sudah di-parse dari response backend)
    semuaGambarSet.addAll(_produkLokal.subGambar);

    // 3. Fallback: query Supabase jika sub_gambar kosong
    // (misal produk lama yang belum ada di tabel katalog_produk_gambar)
    if (semuaGambarSet.length <= 1) {
      final gambarDariSupabase = await _detailService
          .getGambarProduk(_produkLokal.idKatalogProduk);
      semuaGambarSet.addAll(gambarDariSupabase);
    }

    // Load data lain paralel
    final results = await Future.wait([
      _detailService.getTotalTerjual(_produkLokal.idKatalogProduk),
      _detailService.getTransaksiProduk(_produkLokal.idKatalogProduk),
    ]);

    final int totalTerjualLocal = results[0] as int;
    final List<Map<String, dynamic>> rawTransaksi = results[1] as List<Map<String, dynamic>>;

    List<Map<String, dynamic>> compiledReviews = [];
    Set<String> processedTrxIds = {};

    // Helper untuk menambahkan review dari detail transaksi jika skor_review != null
    void addReviewFromTransaksi(List<Map<String, dynamic>> listData) {
      for (var dt in listData) {
        if (dt['transaksi'] is Map) {
          final t = Map<String, dynamic>.from(dt['transaksi'] as Map);
          if (t['skor_review'] != null) {
            final String trxId = t['id_transaksi']?.toString() ?? t['id']?.toString() ?? t.hashCode.toString();
            if (!processedTrxIds.contains(trxId)) {
              compiledReviews.add(t);
              processedTrxIds.add(trxId);
            }
          }
        }
      }
    }

    // 1. Masukkan review dari transaksi produk lokal
    addReviewFromTransaksi(rawTransaksi);

    // 2. Cari transaksi dari cabang lain yang memiliki produk dengan nama yang sama
    final String namaProdukSearch = _produkLokal.namaProduk.trim().toLowerCase();

    for (String idCabang in widget.semuaIdCabang) {
      try {
        final detailCabang = await _cabangDetailService.getDetailCabang(idCabang);
        if (detailCabang != null && detailCabang['reviews'] is List) {
          for (var r in (detailCabang['reviews'] as List)) {
            if (r is Map) {
              final produkField = r['produk'];
              bool match = false;
              if (produkField is List) {
                match = produkField.any((p) => p.toString().trim().toLowerCase() == namaProdukSearch);
              } else if (produkField is String) {
                match = produkField.trim().toLowerCase() == namaProdukSearch;
              }

              if (match) {
                final String trxId = r['id_transaksi']?.toString() ?? r['id']?.toString() ?? r['transaksi_id']?.toString() ?? r.hashCode.toString();
                if (!processedTrxIds.contains(trxId)) {
                  compiledReviews.add({
                    'id_transaksi': r['id_transaksi'] ?? r['id'] ?? r['transaksi_id'],
                    'skor_review': r['skor_review'],
                    'komentar_review': r['comment'],
                    'gambar_review': r['gambar_review'],
                    'pengguna': {
                      'nama': r['user'],
                      'gambar_profile': r['gambar_profile'],
                    }
                  });
                  processedTrxIds.add(trxId);
                }
              }
            }
          }
        }
      } catch (_) {}
    }

    if (!mounted) return;

    setState(() {
      _gambarList = semuaGambarSet.toList();
      _totalTerjual = totalTerjualLocal;
      _reviews = compiledReviews;
      _loadingData = false;
      _currentPage = 0;
    });
  }

  Future<void> _toggleStatus(bool value) async {
    setState(() => _updatingStatus = true);

    final ok = await _detailService.updateStatusProdukSemuaCabang(
      namaProduk: _produkLokal.namaProduk,
      idCabangList: widget.semuaIdCabang,
      isAktif: value,
    );

    if (!mounted) return;

    setState(() {
      _updatingStatus = false;
      if (ok) _isAktif = value;
    });

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? 'Status diubah ke ${value ? "Aktif" : "Nonaktif"} untuk semua cabang'
          : 'Gagal mengubah status'),
      backgroundColor: ok ? Colors.green : Colors.redAccent,
    ));

    if (ok) widget.onRefresh?.call();
  }

  void _confirmHapus() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1A2236),
        title: const Text('Hapus Produk',
            style: TextStyle(color: Colors.white)),
        content: Text(
          'Hapus "${_produkLokal.namaProduk}" dari SEMUA cabang?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal',
                style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(dialogContext);
              final ok =
                  await widget.service.hapusProdukSemuaCabang(
                idProdukUtama: _produkLokal.idKatalogProduk,
                idCabangList: widget.semuaIdCabang,
                namaProduk: _produkLokal.namaProduk,
              );
              if (!mounted) return;
              if (ok) {
                widget.onRefresh?.call();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                        'Produk berhasil dihapus dari semua cabang'),
                    backgroundColor: Colors.green,
                  ),
                );
                Navigator.pop(context, true);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Gagal menghapus produk'),
                    backgroundColor: Colors.redAccent,
                  ),
                );
              }
            },
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );
  }

  String _formatHarga(dynamic value) {
    if (value == null) return '0';
    String valStr = value.toString().replaceAll(RegExp(r'\D'), '');
    if (valStr.isEmpty) return '0';

    final parsed = int.tryParse(valStr);
    if (parsed == null) return valStr;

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
              'Detail Produk',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
            ),
            CircleAvatar(
              backgroundColor: Colors.black45,
              child: PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                color: const Color(0xFF0A192F),
                elevation: 4,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                onSelected: (value) async {
                  if (value == 'edit') {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OwnerProdukEditPage(
                          service: widget.service,
                          idCabang: widget.idCabang,
                          semuaIdCabang: widget.semuaIdCabang,
                          produk: _produkLokal,
                        ),
                      ),
                    );
                    if (result != null && mounted) {
                      if (result is KatalogProdukModel) {
                        setState(() => _produkLokal = result);
                      }
                      _loadAllData();
                      widget.onRefresh?.call();
                    }
                  } else if (value == 'hapus') {
                    _confirmHapus();
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(children: [
                      Icon(Icons.edit,
                          color: Color(0xFFFF8C00), size: 18),
                      SizedBox(width: 8),
                      Text('Edit',
                          style: TextStyle(color: Colors.white)),
                    ]),
                  ),
                  const PopupMenuItem(
                    value: 'hapus',
                    child: Row(children: [
                      Icon(Icons.delete,
                          color: Colors.redAccent, size: 18),
                      SizedBox(width: 8),
                      Text('Hapus',
                          style: TextStyle(color: Colors.white)),
                    ]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);

    return Scaffold(
      backgroundColor: primaryBg,
      body: _loadingData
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

    final String title = _produkLokal.namaProduk;
    final String price = _formatHarga(_produkLokal.estimasiHarga);
    final String deskripsi = _produkLokal.deskripsi.isNotEmpty
        ? _produkLokal.deskripsi
        : 'Tidak ada deskripsi produk.';
    final String garansi = _produkLokal.garansi.isNotEmpty ? _produkLokal.garansi : '-';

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
                      _isAktif ? 'Aktif' : 'Nonaktif',
                      _isAktif ? Colors.green : Colors.grey,
                      isSolid: true,
                    ),
                    const Spacer(),
                    _buildBadge('${_produkLokal.stok} Stok', accentBlue, isSolid: true),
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
                const SizedBox(height: 16),

                // ── Price ───────────────────────────────────────────────
                Text(
                  'Rp $price',
                  style: const TextStyle(
                    color: accentOrange,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

                // ── Toggle Status ──────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Status Produk (Semua Cabang)',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isAktif
                                ? 'Produk tersedia untuk dibeli'
                                : 'Produk tidak tersedia',
                            style: TextStyle(
                              color: _isAktif
                                  ? Colors.greenAccent
                                  : Colors.white38,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      _updatingStatus
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: accentOrange,
                                strokeWidth: 2,
                              ),
                            )
                          : Switch(
                              value: _isAktif,
                              onChanged: _toggleStatus,
                              activeColor: accentOrange,
                            ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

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
}