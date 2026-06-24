import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:teknisiku/service/katalog_produk_detail_service.dart';
import 'package:teknisiku/service/teknisi_katalog_service.dart';

class DetailProdukTeknisiPage extends StatefulWidget {
  final String idKatalogProduk;
  final String idCabang;

  const DetailProdukTeknisiPage({
    super.key,
    required this.idKatalogProduk,
    required this.idCabang,
  });

  @override
  State<DetailProdukTeknisiPage> createState() =>
      _DetailProdukTeknisiPageState();
}

class _DetailProdukTeknisiPageState extends State<DetailProdukTeknisiPage> {
  final TeknisiKatalogService _service = TeknisiKatalogService();
  final KatalogProdukDetailService _detailService =
      KatalogProdukDetailService();

  final PageController _pageController = PageController();

  Map<String, dynamic>? _produk;
  List<String> _gambarList = [];
  int _currentPage = 0;
  bool _isLoading = true;
  bool _isSavingStatus = false;

  int _totalTerjual = 0;
  List<Map<String, dynamic>> _reviews = [];

  late final String _cleanIdKatalog;
  late final String _cleanIdCabang;

  static const Color _bgDark = Color(0xFF0A0E1A);
  static const Color _cardBg = Color(0xFF1A2236);
  static const Color _orange = Color(0xFFE8A020);

  @override
  void initState() {
    super.initState();
    _cleanIdKatalog = widget.idKatalogProduk.replaceAll('"', '').trim();
    _cleanIdCabang = widget.idCabang.replaceAll('"', '').trim();
    _loadData();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // ════════════════════════════════════════════════════════════════════════
  // DATA LOADING
  // ════════════════════════════════════════════════════════════════════════
  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        _service.getProdukByCabang(_cleanIdCabang),
        _service.getTransaksiByProduk(_cleanIdKatalog),
        _detailService.getTransaksiProduk(_cleanIdKatalog),
      ]);

      if (!mounted) return;

      final listProduk      = results[0] as List<Map<String, dynamic>>;
      final transaksiList   = results[1] as List<Map<String, dynamic>>;
      final detailTransaksi = results[2] as List<Map<String, dynamic>>;

      // ── Cari produk yang cocok ────────────────────────────────────────
      final matched = listProduk
          .where(
            (p) =>
                (p['id_katalog_produk'] ?? '')
                    .toString()
                    .replaceAll('"', '')
                    .trim() ==
                _cleanIdKatalog,
          )
          .toList();

      Map<String, dynamic>? produkData =
          matched.isNotEmpty ? matched.first : null;

      // ── Hitung total terjual (dari transaksiList nested) ──────────────
      int totalTerjual = 0;
      for (final item in transaksiList) {
        final transaksi = item['transaksi'] as Map<String, dynamic>? ?? {};
        final status =
            (transaksi['status_servis'] ?? transaksi['status'] ?? '')
                .toString()
                .toLowerCase()
                .trim();
        const finishedStatuses = {'selesai', 'completed', 'done', 'finish'};
        if (finishedStatuses.contains(status)) {
          final jumlah = item['jumlah'];
          if (jumlah is int) {
            totalTerjual += jumlah;
          } else if (jumlah != null) {
            totalTerjual += int.tryParse(jumlah.toString()) ?? 0;
          }
        }
      }

      // ── Ambil ulasan dari detailTransaksi (skor ada di nested transaksi) ──
      final List<Map<String, dynamic>> reviews = detailTransaksi
          .where((item) {
            final t = item['transaksi'];
            return t is Map && t['skor_review'] != null;
          })
          .map((item) {
            final t = Map<String, dynamic>.from(item['transaksi'] as Map);
            return {
              ...t,
              if (item['nama_produk'] != null)
                'nama_produk': item['nama_produk'],
            };
          })
          .toList();

      debugPrint('📊 Total ulasan ditemukan: ${reviews.length}');

      // ── Auto-nonaktif jika stok = 0 ───────────────────────────────────
      if (produkData != null) {
        final stok = int.tryParse(produkData['stok']?.toString() ?? '0') ?? 0;
        if (stok == 0 && produkData['status_produk'] == 'aktif') {
          await _service.updateStatusProduk(_cleanIdKatalog, 'nonaktif');
          produkData['status_produk'] = 'nonaktif';
        }
      }

      // ── Gambar ────────────────────────────────────────────────────────
      final Set<String> gambarSet = {};
      if (produkData != null) {
        final gambarUtama = (produkData['gambar'] ?? '').toString().trim();
        if (gambarUtama.isNotEmpty) gambarSet.add(gambarUtama);

        final subGambar = produkData['sub_gambar'];
        if (subGambar is List) {
          for (final e in subGambar) {
            final url = e?.toString().trim() ?? '';
            if (url.isNotEmpty) gambarSet.add(url);
          }
        }

        final gambarById = await _service.getGambarProduk(_cleanIdKatalog);
        gambarSet.addAll(gambarById);

        final gambarCrossId = await _service.getGambarProdukByIdList(
          _cleanIdKatalog,
          _cleanIdCabang,
        );
        gambarSet.addAll(gambarCrossId);
      }

      if (!mounted) return;

      setState(() {
        _produk       = produkData;
        _gambarList   = gambarSet.toList();
        _totalTerjual = totalTerjual;
        _reviews      = reviews;
        _isLoading    = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      debugPrint('ERROR _loadData DetailProdukTeknisi: $e');
    }
  }

  // ════════════════════════════════════════════════════════════════════════
  // HELPERS
  // ════════════════════════════════════════════════════════════════════════
  String _formatHarga(dynamic harga) {
    final val = double.tryParse(harga?.toString() ?? '0') ?? 0;
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(val);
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

  // ════════════════════════════════════════════════════════════════════════
  // TOGGLE STATUS
  // ════════════════════════════════════════════════════════════════════════
  Future<void> _toggleStatus() async {
    if (_produk == null || _isSavingStatus) return;

    final stok = int.tryParse(_produk!['stok']?.toString() ?? '0') ?? 0;
    final statusSaat = (_produk!['status_produk'] ?? 'nonaktif').toString();
    final isAktifSaat = statusSaat == 'aktif';

    if (!isAktifSaat && stok == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Tidak bisa mengaktifkan produk dengan stok 0. Tambah stok terlebih dahulu.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final statusBaru = isAktifSaat ? 'nonaktif' : 'aktif';
    setState(() => _isSavingStatus = true);

    final ok = await _service.updateStatusProduk(_cleanIdKatalog, statusBaru);

    if (!mounted) return;
    setState(() => _isSavingStatus = false);

    if (ok) {
      setState(() => _produk!['status_produk'] = statusBaru);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Status diubah ke $statusBaru (cabang ini)'
              : 'Gagal mengubah status produk',
        ),
        backgroundColor: ok ? _orange : Colors.redAccent,
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════
  // EDIT STOK BOTTOM SHEET
  // ════════════════════════════════════════════════════════════════════════
  void _showEditStokSheet() {
    if (_produk == null) return;
    int stokSaat = int.tryParse(_produk!['stok']?.toString() ?? '0') ?? 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0A192F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 14,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 30,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const Text(
                    'Edit Stok Produk',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Perubahan stok hanya berlaku untuk cabang ini',
                    style: TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () {
                          if (stokSaat > 0) setSheet(() => stokSaat--);
                        },
                        child: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: const Color(0xFF101D35),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.remove,
                              color: Colors.white, size: 22),
                        ),
                      ),
                      const SizedBox(width: 28),
                      Text(
                        '$stokSaat',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 28),
                      GestureDetector(
                        onTap: () => setSheet(() => stokSaat++),
                        child: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: _orange,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.add,
                              color: Colors.white, size: 22),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _orange,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        final scaffoldMsg = ScaffoldMessenger.of(context);
                        Navigator.of(context).pop();

                        showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (_) => const Center(
                            child: CircularProgressIndicator(color: _orange),
                          ),
                        );

                        final ok = await _service.updateStok(
                            _cleanIdKatalog, stokSaat);

                        if (mounted) Navigator.of(context).pop();

                        if (ok && mounted) {
                          final statusLama =
                              (_produk!['status_produk'] ?? 'nonaktif')
                                  .toString();

                          if (stokSaat == 0 && statusLama == 'aktif') {
                            await _service.updateStatusProduk(
                                _cleanIdKatalog, 'nonaktif');
                            if (mounted) {
                              setState(() {
                                _produk!['stok'] = stokSaat;
                                _produk!['status_produk'] = 'nonaktif';
                              });
                            }
                          } else if (stokSaat > 0 &&
                              statusLama == 'nonaktif') {
                            await _service.updateStatusProduk(
                                _cleanIdKatalog, 'aktif');
                            if (mounted) {
                              setState(() {
                                _produk!['stok'] = stokSaat;
                                _produk!['status_produk'] = 'aktif';
                              });
                            }
                          } else {
                            if (mounted) {
                              setState(() => _produk!['stok'] = stokSaat);
                            }
                          }
                        }

                        final stokLama =
                            int.tryParse(
                                    _produk!['stok']?.toString() ?? '0') ??
                                0;
                        String pesan;
                        if (!ok) {
                          pesan = 'Gagal memperbarui stok';
                        } else if (stokSaat == 0) {
                          pesan =
                              'Stok diperbarui. Produk otomatis dinonaktifkan.';
                        } else if (stokSaat > 0 && stokLama == 0) {
                          pesan =
                              'Stok diperbarui. Produk otomatis diaktifkan.';
                        } else {
                          pesan = 'Stok berhasil diperbarui';
                        }

                        scaffoldMsg.showSnackBar(
                          SnackBar(
                            content: Text(pesan),
                            backgroundColor:
                                ok ? _orange : Colors.redAccent,
                          ),
                        );
                      },
                      child: const Text(
                        'Simpan Stok',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ════════════════════════════════════════════════════════════════════════
  // CAROUSEL
  // ════════════════════════════════════════════════════════════════════════
  Widget _buildCarousel() {
    if (_gambarList.isEmpty) {
      return Container(
        height: 280,
        width: double.infinity,
        color: _cardBg,
        child: const Icon(Icons.image_not_supported,
            color: Colors.white30, size: 50),
      );
    }

    return Stack(
      children: [
        SizedBox(
          height: 280,
          child: PageView.builder(
            controller: _pageController,
            itemCount: _gambarList.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (_, i) => Image.network(
              _gambarList[i],
              fit: BoxFit.cover,
              width: double.infinity,
              errorBuilder: (_, __, ___) => Container(
                color: _cardBg,
                child: const Center(
                  child: Icon(Icons.broken_image,
                      color: Colors.white30, size: 50),
                ),
              ),
            ),
          ),
        ),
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
              '${_currentPage + 1} / ${_gambarList.length}',
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12),
            ),
          ),
        ),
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
                  width: _currentPage == i ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _currentPage == i ? _orange : Colors.white38,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════════════════════
  // INFO CARD
  // ════════════════════════════════════════════════════════════════════════
  Widget _infoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: _orange, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: Colors.white38, fontSize: 11)),
                const SizedBox(height: 2),
                Text(
                  value.isEmpty ? '-' : value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════
  // REVIEW HEADER
  // ════════════════════════════════════════════════════════════════════════
  Widget _buildReviewHeader() {
    final total = _reviews.length;
    int sum = 0;
    for (final r in _reviews) {
      sum += int.tryParse(r['skor_review'].toString()) ?? 0;
    }
    final avg = total > 0 ? sum / total : 0.0;

    return Row(
      children: [
        const Text(
          'Ulasan Produk',
          style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold),
        ),
        const Spacer(),
        const Icon(Icons.star_rounded, color: _orange, size: 16),
        const SizedBox(width: 4),
        Text(
          avg.toStringAsFixed(1),
          style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13),
        ),
        const SizedBox(width: 4),
        Text(
          '($total)',
          style: const TextStyle(color: Colors.white38, fontSize: 12),
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════════════════════
  // REVIEW CARD
  // ════════════════════════════════════════════════════════════════════════
  Widget _buildReviewCard(Map<String, dynamic> review) {
    final skor       = int.tryParse(review['skor_review'].toString()) ?? 0;
    final komentar   = review['komentar_review']?.toString() ?? '';
    final gambar     = review['gambar_review']?.toString() ?? '';
    final namaUser   = review['pengguna']?['nama']?.toString() ?? 'Pengguna';
    final fotoUser   = review['pengguna']?['gambar_profile']?.toString() ?? '';
    final namaProduk = review['nama_produk']?.toString() ?? '';

    final String badgeLabel;
    final Color badgeColor;
    if (skor >= 4) {
      badgeLabel = 'Puas';
      badgeColor = _orange;
    } else if (skor == 3) {
      badgeLabel = 'Cukup Puas';
      badgeColor = Colors.amber;
    } else {
      badgeLabel = 'Tidak Puas';
      badgeColor = Colors.redAccent;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Baris 1: Avatar + Nama + Badge ─────────────────────────
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundImage:
                    fotoUser.isNotEmpty ? NetworkImage(fotoUser) : null,
                backgroundColor: Colors.white12,
                child: fotoUser.isEmpty
                    ? const Icon(Icons.person,
                        color: Colors.white38, size: 20)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  namaUser,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badgeLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // ── Baris 2: Bintang ────────────────────────────────────────
          Row(
            children: List.generate(5, (i) {
              return Icon(
                i < skor
                    ? Icons.star_rounded
                    : Icons.star_border_rounded,
                color: _orange,
                size: 18,
              );
            }),
          ),

          // ── Komentar ────────────────────────────────────────────────
          if (komentar.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              komentar,
              style: const TextStyle(
                  color: Colors.white70, fontSize: 13, height: 1.5),
            ),
          ],

          // ── Foto ulasan ─────────────────────────────────────────────
          if (gambar.isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                gambar,
                height: 100,
                width: 100,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ],

          // ── Chip nama produk ─────────────────────────────────────────
          if (namaProduk.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                namaProduk,
                style: const TextStyle(
                    color: Colors.white54, fontSize: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: _bgDark,
        body: Center(
          child: CircularProgressIndicator(color: _orange),
        ),
      );
    }

    if (_produk == null) {
      return Scaffold(
        backgroundColor: _bgDark,
        appBar: _buildAppBar(showMenu: false),
        body: const Center(
          child: Text(
            'Produk tidak ditemukan.',
            style: TextStyle(color: Colors.white54),
          ),
        ),
      );
    }

    final nama        = (_produk!['nama_produk'] ?? '-').toString();
    final harga       = _formatHarga(_produk!['estimasi_harga'] ?? _produk!['harga']);
    final stok        = int.tryParse(_produk!['stok']?.toString() ?? '0') ?? 0;
    final garansi     = (_produk!['garansi'] ?? '-').toString();
    final deskripsi   = (_produk!['deskripsi'] ?? '-').toString();
    final spesifikasi = (_produk!['spesifikasi'] ?? '').toString();
    final status      = (_produk!['status_produk'] ?? 'nonaktif').toString();
    final isAktif     = status == 'aktif';

    return Scaffold(
      backgroundColor: _bgDark,
      appBar: _buildAppBar(showMenu: true),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCarousel(),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Nama + badge status ───────────────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          nama,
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
                          color: isAktif
                              ? Colors.green.withOpacity(0.2)
                              : Colors.grey.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isAktif ? Colors.green : Colors.grey,
                          ),
                        ),
                        child: Text(
                          isAktif ? 'Aktif' : 'Nonaktif',
                          style: TextStyle(
                            color: isAktif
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

                  // ── Harga ─────────────────────────────────────────────
                  Text(
                    harga,
                    style: const TextStyle(
                      color: _orange,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Toggle Status ─────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: _cardBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Status Produk (Cabang Ini)',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isAktif
                                  ? 'Produk tersedia untuk dibeli'
                                  : stok == 0
                                      ? 'Stok habis — tambah stok untuk aktifkan'
                                      : 'Produk tidak tersedia',
                              style: TextStyle(
                                color: isAktif
                                    ? Colors.greenAccent
                                    : stok == 0
                                        ? Colors.redAccent
                                        : Colors.white38,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        _isSavingStatus
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                    color: _orange, strokeWidth: 2),
                              )
                            : Switch(
                                value: isAktif,
                                onChanged: stok == 0 && !isAktif
                                    ? null
                                    : (_) => _toggleStatus(),
                                activeColor: _orange,
                              ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Stok + Garansi ────────────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: _infoCard(
                          icon: Icons.layers_outlined,
                          label: 'Stok',
                          value: '$stok unit',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _infoCard(
                          icon: Icons.verified_outlined,
                          label: 'Garansi',
                          value: garansi,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // ── Total Terjual ─────────────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _cardBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.shopping_bag_outlined,
                            color: _orange, size: 22),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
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

                  // ── Deskripsi ─────────────────────────────────────────
                  const Text(
                    'Deskripsi',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _cardBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      deskripsi.isNotEmpty
                          ? deskripsi
                          : 'Belum ada deskripsi.',
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          height: 1.6),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Spesifikasi ───────────────────────────────────────
                  if (spesifikasi.isNotEmpty) ...[
                    const Text(
                      'Spesifikasi',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _cardBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        spesifikasi,
                        style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            height: 1.6),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ] else
                    const SizedBox(height: 8),

                  // ── Ulasan Produk ─────────────────────────────────────
                  _buildReviewHeader(),
                  const SizedBox(height: 12),

                  if (_reviews.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: _cardBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Text(
                          'Belum ada ulasan untuk produk ini',
                          style: TextStyle(color: Colors.white38),
                        ),
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _reviews.length,
                      itemBuilder: (_, i) =>
                          _buildReviewCard(_reviews[i]),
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

  // ════════════════════════════════════════════════════════════════════════
  // APP BAR
  // ════════════════════════════════════════════════════════════════════════
  PreferredSizeWidget _buildAppBar({required bool showMenu}) {
    return AppBar(
      backgroundColor: _bgDark,
      elevation: 0,
      leading: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.arrow_back_ios_new,
              color: Colors.white, size: 18),
        ),
      ),
      title: const Text(
        'Detail Produk',
        style: TextStyle(
            color: Colors.white, fontWeight: FontWeight.bold),
      ),
      actions: showMenu
          ? [
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                color: _cardBg,
                elevation: 4,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                onSelected: (val) {
                  if (val == 'edit_stok') _showEditStokSheet();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'edit_stok',
                    child: Row(
                      children: [
                        Icon(Icons.edit_note, color: _orange, size: 18),
                        SizedBox(width: 8),
                        Text('Edit Stok',
                            style: TextStyle(color: Colors.white)),
                      ],
                    ),
                  ),
                ],
              ),
            ]
          : null,
    );
  }
}