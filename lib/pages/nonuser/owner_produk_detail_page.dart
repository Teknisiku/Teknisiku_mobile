import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:teknisiku/models/katalog_produk_model.dart';
import 'package:teknisiku/service/katalog_produk_service.dart';
import 'package:teknisiku/service/katalog_produk_detail_service.dart';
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

  late KatalogProdukModel _produkLokal;
  List<String> _gambarList = [];
  int _totalTerjual = 0;
  List<Map<String, dynamic>> _transaksiList = [];
  bool _loadingData = true;
  bool _updatingStatus = false;
  late bool _isAktif;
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

    if (!mounted) return;

    setState(() {
      _gambarList = semuaGambarSet.toList();
      _totalTerjual = results[0] as int;
      _transaksiList = results[1] as List<Map<String, dynamic>>;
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

  // ── Carousel ─────────────────────────────────────────────────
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
            onPageChanged: (index) =>
                setState(() => _currentGambarIndex = index),
            itemBuilder: (context, index) {
              return Image.network(
                _gambarList[index],
                fit: BoxFit.cover,
                width: double.infinity,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: const Color(0xFF1A2236),
                    child: const Center(
                      child: Icon(Icons.broken_image,
                          color: Colors.white30, size: 50),
                    ),
                  );
                },
              );
            },
          ),
        ),
        // Counter kanan bawah
        Positioned(
          bottom: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 6),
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
                  margin:
                      const EdgeInsets.symmetric(horizontal: 3),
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

  // ── Stok Card ─────────────────────────────────────────────────
  Widget _stokCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2236),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.layers_outlined,
              color: Color(0xFFE8A020), size: 22),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Stok',
                  style: TextStyle(
                      color: Colors.white38, fontSize: 11)),
              const SizedBox(height: 2),
              Text(
                '${_produkLokal.stok} unit',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Info Card ─────────────────────────────────────────────────
  Widget _infoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2236),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFE8A020), size: 22),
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

  // ── Transaksi + Review Card ───────────────────────────────────
  Widget _buildTransaksiCard(Map<String, dynamic> item, int index) {
    final transaksi =
        item['transaksi'] as Map<String, dynamic>? ?? {};
    final pengguna = transaksi['pengguna'] as Map<String, dynamic>?;
    final String namaUser = pengguna?['nama']?.toString() ?? 'Pengguna';
    final String fotoUser = pengguna?['gambar_profile']?.toString() ?? '';
    final jumlah = item['jumlah'] as int? ?? 0;
    final harga =
        (item['harga_produk'] as num?)?.toDouble() ?? 0;
    final status =
        transaksi['status_servis']?.toString() ?? '-';
    final tanggal =
        _formatTanggal(transaksi['tanggal_order']?.toString());
    final skor = transaksi['skor_review'] as int?;
    final komentar = transaksi['komentar_review']?.toString();
    final gambarReview = transaksi['gambar_review']?.toString();
    final totalBayar =
        (transaksi['total_bayar'] as num?)?.toDouble() ?? 0;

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
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2236),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(tanggal,
                  style: const TextStyle(
                      color: Colors.white54, fontSize: 12)),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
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
                style: const TextStyle(
                    color: Colors.white, fontSize: 13),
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

          // Review
          if (skor != null) ...[
            const SizedBox(height: 12),
            const Divider(color: Colors.white12),
            const SizedBox(height: 8),
            Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: Colors.black26,
                  backgroundImage: fotoUser.isNotEmpty ? NetworkImage(fotoUser) : null,
                  child: fotoUser.isEmpty ? const Icon(Icons.person, color: Colors.white38, size: 12) : null,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    namaUser,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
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
            if (gambarReview != null &&
                gambarReview.isNotEmpty) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  gambarReview,
                  height: 100,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const SizedBox.shrink(),
                ),
              ),
            ],
          ] else ...[
            const SizedBox(height: 8),
            const Text('Belum ada review',
                style: TextStyle(
                    color: Colors.white24, fontSize: 12)),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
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
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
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
                  Icon(Icons.edit,
                      color: Color(0xFFE8A020), size: 18),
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
        ],
      ),
      body: _loadingData
          ? const Center(
              child: CircularProgressIndicator(
                  color: Color(0xFFE8A020)))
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
                        // Nama + Status
                        Row(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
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
                              padding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4),
                              decoration: BoxDecoration(
                                color: _isAktif
                                    ? Colors.green
                                        .withOpacity(0.2)
                                    : Colors.grey
                                        .withOpacity(0.2),
                                borderRadius:
                                    BorderRadius.circular(20),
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
                          _formatHarga(
                              _produkLokal.estimasiHarga),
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
                            borderRadius:
                                BorderRadius.circular(12),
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
                                        fontWeight:
                                            FontWeight.w600),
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
                                      child:
                                          CircularProgressIndicator(
                                        color:
                                            Color(0xFFE8A020),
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

                        // Stok + Garansi
                        Row(
                          children: [
                            Expanded(child: _stokCard()),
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
                            borderRadius:
                                BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                  Icons.shopping_bag_outlined,
                                  color: Color(0xFFE8A020),
                                  size: 22),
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
                                      fontWeight:
                                          FontWeight.bold,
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
                            borderRadius:
                                BorderRadius.circular(12),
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
                              padding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8A020)
                                    .withOpacity(0.15),
                                borderRadius:
                                    BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${_transaksiList.length} transaksi',
                                style: const TextStyle(
                                    color: Color(0xFFE8A020),
                                    fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        _transaksiList.isEmpty
                            ? Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color:
                                      const Color(0xFF1A2236),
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
                                itemCount: _transaksiList.length,
                                itemBuilder: (context, index) =>
                                    _buildTransaksiCard(
                                        _transaksiList[index],
                                        index),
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