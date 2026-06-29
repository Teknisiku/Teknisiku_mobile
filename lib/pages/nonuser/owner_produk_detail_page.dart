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

  // FIX #1: satu nama konsisten untuk index carousel
  int _currentGambarIndex = 0;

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

    final Set<String> semuaGambarSet = {};

    if (_produkLokal.gambar.isNotEmpty) {
      semuaGambarSet.add(_produkLokal.gambar);
    }
    semuaGambarSet.addAll(_produkLokal.subGambar);

    if (semuaGambarSet.length <= 1) {
      final gambarDariSupabase = await _detailService
          .getGambarProduk(_produkLokal.idKatalogProduk);
      semuaGambarSet.addAll(gambarDariSupabase);
    }

    final results = await Future.wait([
      _detailService.getTotalTerjual(_produkLokal.idKatalogProduk),
      _detailService.getTransaksiProduk(_produkLokal.idKatalogProduk),
    ]);

    final int totalTerjualLocal = results[0] as int;
    final List<Map<String, dynamic>> rawTransaksi =
        results[1] as List<Map<String, dynamic>>;

    List<Map<String, dynamic>> compiledReviews = [];
    Set<String> processedTrxIds = {};

    void addReviewFromTransaksi(List<Map<String, dynamic>> listData) {
      for (var dt in listData) {
        if (dt['transaksi'] is Map) {
          final t = Map<String, dynamic>.from(dt['transaksi'] as Map);
          if (t['skor_review'] != null) {
            final String trxId = t['id_transaksi']?.toString() ??
                t['id']?.toString() ??
                t.hashCode.toString();
            if (!processedTrxIds.contains(trxId)) {
              compiledReviews.add(t);
              processedTrxIds.add(trxId);
            }
          }
        }
      }
    }

    addReviewFromTransaksi(rawTransaksi);

    final String namaProdukSearch =
        _produkLokal.namaProduk.trim().toLowerCase();

    for (String idCabang in widget.semuaIdCabang) {
      try {
        final detailCabang =
            await _cabangDetailService.getDetailCabang(idCabang);
        if (detailCabang != null && detailCabang['reviews'] is List) {
          for (var r in (detailCabang['reviews'] as List)) {
            if (r is Map) {
              final produkField = r['produk'];
              bool match = false;
              if (produkField is List) {
                match = produkField.any(
                    (p) => p.toString().trim().toLowerCase() == namaProdukSearch);
              } else if (produkField is String) {
                match = produkField.trim().toLowerCase() == namaProdukSearch;
              }

              if (match) {
                final String trxId = r['id_transaksi']?.toString() ??
                    r['id']?.toString() ??
                    r['transaksi_id']?.toString() ??
                    r.hashCode.toString();
                if (!processedTrxIds.contains(trxId)) {
                  compiledReviews.add({
                    'id_transaksi':
                        r['id_transaksi'] ?? r['id'] ?? r['transaksi_id'],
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
      _currentGambarIndex = 0;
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
        title:
            const Text('Hapus Produk', style: TextStyle(color: Colors.white)),
        content: Text(
          'Hapus "${_produkLokal.namaProduk}" dari SEMUA cabang?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child:
                const Text('Batal', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(dialogContext);
              final ok = await widget.service.hapusProdukSemuaCabang(
                idProdukUtama: _produkLokal.idKatalogProduk,
                idCabangList: widget.semuaIdCabang,
                namaProduk: _produkLokal.namaProduk,
              );
              if (!mounted) return;
              if (ok) {
                widget.onRefresh?.call();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content:
                        Text('Produk berhasil dihapus dari semua cabang'),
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

  String _formatHarga(double harga) {
    return NumberFormat.currency(
            locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0)
        .format(harga);
  }

  String _formatTanggal(String? tanggal) {
    if (tanggal == null) return '-';
    try {
      final dt = DateTime.parse(tanggal).toLocal();
      return DateFormat('dd MMM yyyy').format(dt);
    } catch (_) {
      return tanggal;
    }
  }

  // ── Carousel ──────────────────────────────────────────────────
  Widget _buildCarousel() {
    if (_gambarList.isEmpty) {
      return Container(
        height: 280,
        width: double.infinity,
        color: const Color(0xFF1A2236),
        child: const Icon(Icons.image_not_supported,
            color: Colors.white30, size: 50),
      );
    }

    return Stack(
      children: [
        SizedBox(
          height: 280,
          child: PageView.builder(
            itemCount: _gambarList.length,
            // FIX #2: pakai _currentGambarIndex bukan _currentPage
            onPageChanged: (index) =>
                setState(() => _currentGambarIndex = index),
            itemBuilder: (context, index) {
              final url = _gambarList[index];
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
                        child: Icon(Icons.memory,
                            color: Colors.white24, size: 80),
                      )
                    : null,
              );
            },
          ),
        ),
        // Counter kanan bawah
        Positioned(
          bottom: 16,
          right: 16,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${_currentGambarIndex + 1} / ${_gambarList.length}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
        // Dot indicator bawah tengah
        if (_gambarList.length > 1)
          Positioned(
            bottom: 16,
            left: 0,
            right: 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _gambarList.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _currentGambarIndex == i ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _currentGambarIndex == i
                        ? const Color(0xFFE8A020)
                        : Colors.white38,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // FIX #3: _stokCard diberi parameter yang benar
  Widget _stokCard({
    required String text,
    required Color color,
    bool isSolid = true,
  }) {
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
            fontWeight: FontWeight.bold),
      ),
    );
  }

  // FIX #4: _infoCard pakai parameter yang konsisten (label & value)
  Widget _infoCard({
    required IconData icon,
    required String label,
    required String value,
    Color color = const Color(0xFF1A2236),
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 9)),
                Text(
                  value,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold),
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

  // FIX #5: _buildTransaksiCard — ambil namaUser & fotoUser dari data, fix bracket
  Widget _buildTransaksiCard(Map<String, dynamic> item, int index) {
    final transaksi = item['transaksi'] as Map<String, dynamic>? ?? {};
    final jumlah = item['jumlah'] as int? ?? 0;
    final harga = (item['harga_produk'] as num?)?.toDouble() ?? 0;
    final status = transaksi['status_servis']?.toString() ?? '-';
    final skor = transaksi['skor_review'] as int?;
    final komentar = transaksi['komentar_review']?.toString();
    final gambarReview = transaksi['gambar_review']?.toString();
    final totalBayar =
        (transaksi['total_bayar'] as num?)?.toDouble() ?? 0;

    // Ambil data pengguna dari nested map
    final pengguna = item['pengguna'] as Map<String, dynamic>? ??
        transaksi['pengguna'] as Map<String, dynamic>? ??
        {};
    final namaUser = pengguna['nama']?.toString() ?? 'Pengguna';
    final fotoUser = pengguna['gambar_profile']?.toString() ?? '';

    Color statusColor;
    switch (status.toLowerCase()) {
      case 'selesai':
        statusColor = Colors.green;
        break;
      case 'proses':
        statusColor = Colors.blue;
        break;
      case 'menunggu':
        statusColor = Colors.orange;
        break;
      default:
        statusColor = Colors.grey;
    }

    final formatHarga = NumberFormat.currency(
        locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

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
          // Header pengguna
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundImage:
                    fotoUser.isNotEmpty ? NetworkImage(fotoUser) : null,
                child: fotoUser.isEmpty
                    ? const Icon(Icons.person,
                        color: Colors.white38, size: 18)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  namaUser,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13),
                ),
              ),
              // Badge status
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: statusColor),
                ),
                child: Text(
                  status,
                  style: TextStyle(color: statusColor, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Info produk
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$jumlah unit × ${formatHarga.format(harga)}',
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
              Text(
                formatHarga.format(totalBayar),
                style: const TextStyle(
                  color: Color(0xFFE8A020),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),

          // Review (hanya tampil jika ada skor)
          if (skor != null) ...[
            const SizedBox(height: 12),
            const Divider(color: Colors.white12),
            const SizedBox(height: 8),
            Row(
              children: [
                Row(
                  children: List.generate(
                    5,
                    (i) => Icon(
                      i < skor ? Icons.star : Icons.star_border,
                      color: const Color(0xFFE8A020),
                      size: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text('$skor/5',
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 12)),
              ],
            ),
            if (komentar != null && komentar.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                '"$komentar"',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            // FIX #6: bracket ditutup dengan benar (] bukan ))
            if (gambarReview != null && gambarReview.isNotEmpty) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  gambarReview, // FIX #7: pakai variabel yang benar
                  height: 100,
                  width: 100,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  // ── FIX #8: hanya satu build() ────────────────────────────────
  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);

    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E1A),
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF1A2236),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.arrow_back_ios_new,
                color: Colors.white, size: 18),
          ),
        ),
        title: const Text(
          'Detail Produk',
          style:
              TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            color: const Color(0xFF1A2236),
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
                  Icon(Icons.edit, color: Color(0xFFE8A020), size: 18),
                  SizedBox(width: 8),
                  Text('Edit', style: TextStyle(color: Colors.white)),
                ]),
              ),
              const PopupMenuItem(
                value: 'hapus',
                child: Row(children: [
                  Icon(Icons.delete, color: Colors.redAccent, size: 18),
                  SizedBox(width: 8),
                  Text('Hapus', style: TextStyle(color: Colors.white)),
                ]),
              ),
            ],
          ),
        ],
      ),
      body: _loadingData
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFE8A020)))
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCarousel(),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Nama + badge status
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                _produkLokal.namaProduk,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: _isAktif
                                    ? Colors.green.withOpacity(0.2)
                                    : Colors.grey.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: _isAktif
                                        ? Colors.green
                                        : Colors.grey),
                              ),
                              child: Text(
                                _isAktif ? 'Aktif' : 'Nonaktif',
                                style: TextStyle(
                                  color: _isAktif
                                      ? Colors.greenAccent
                                      : Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Harga
                        Text(
                          _formatHarga(_produkLokal.estimasiHarga),
                          style: const TextStyle(
                            color: Color(0xFFE8A020),
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Toggle Status
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A2236),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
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
                                        color: Color(0xFFE8A020),
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Switch(
                                      value: _isAktif,
                                      onChanged: _toggleStatus,
                                      activeColor:
                                          const Color(0xFFE8A020),
                                    ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // FIX #9: _stokCard & _infoCard dipanggil dengan parameter yang benar
                        Row(
                          children: [
                            Expanded(
                              child: _stokCard(
                                text: 'Stok: ${_produkLokal.stok}',
                                color: _produkLokal.stok > 0
                                    ? Colors.green.withOpacity(0.3)
                                    : Colors.red.withOpacity(0.3),
                                isSolid: true,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _infoCard(
                                icon: Icons.verified_outlined,
                                label: 'Garansi',
                                value: _produkLokal.garansi,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Total Terjual
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A2236),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.shopping_bag_outlined,
                                  color: Color(0xFFE8A020), size: 22),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  const Text('Total Terjual',
                                      style: TextStyle(
                                          color: Colors.white38,
                                          fontSize: 11)),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$_totalTerjual unit',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Deskripsi
                        const Text('Deskripsi',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A2236),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _produkLokal.deskripsi,
                            style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                                height: 1.6),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Riwayat Transaksi & Review
                        // FIX: pakai _reviews, bukan _transaksiList
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Riwayat Transaksi & Review',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8A020)
                                    .withOpacity(0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${_reviews.length} transaksi',
                                style: const TextStyle(
                                    color: Color(0xFFE8A020),
                                    fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        _reviews.isEmpty
                            ? Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1A2236),
                                  borderRadius:
                                      BorderRadius.circular(12),
                                ),
                                child: const Center(
                                  child: Text(
                                    'Belum ada transaksi untuk produk ini',
                                    style: TextStyle(
                                        color: Colors.white38),
                                  ),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                physics:
                                    const NeverScrollableScrollPhysics(),
                                itemCount: _reviews.length,
                                itemBuilder: (context, index) =>
                                    _buildTransaksiCard(
                                        _reviews[index], index),
                              ),

                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}