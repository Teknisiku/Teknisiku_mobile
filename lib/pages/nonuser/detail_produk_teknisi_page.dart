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
  List<Map<String, dynamic>> _transaksiList = [];

  late final String _cleanIdKatalog;
  late final String _cleanIdCabang;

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

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        _service.getProdukByCabang(_cleanIdCabang),
        _detailService.getTotalTerjual(_cleanIdKatalog),
        _detailService.getTransaksiProduk(_cleanIdKatalog),
      ]);

      if (!mounted) return;

      final listProduk = results[0] as List<Map<String, dynamic>>;
      final totalTerjual = results[1] as int;
      final transaksiList = results[2] as List<Map<String, dynamic>>;

      final matched = listProduk.where((p) =>
          (p['id_katalog_produk'] ?? '')
              .toString()
              .replaceAll('"', '')
              .trim() ==
          _cleanIdKatalog).toList();

      final produkData = matched.isNotEmpty ? matched.first : null;

      final Set<String> gambarSet = {};

      if (produkData != null) {
        // 1. Gambar utama dari kolom 'gambar' — PASTI ada
        final gambarUtama = (produkData['gambar'] ?? '').toString().trim();
        if (gambarUtama.isNotEmpty) gambarSet.add(gambarUtama);

        // 2. Sub-gambar dari field JSON kalau ada
        final subGambar = produkData['sub_gambar'];
        if (subGambar is List) {
          for (final e in subGambar) {
            final url = e?.toString().trim() ?? '';
            if (url.isNotEmpty) gambarSet.add(url);
          }
        }

        // 3. Fetch dari tabel katalog_produk_gambar pakai id ini
        final gambarById = await _service.getGambarProduk(_cleanIdKatalog);
        debugPrint('🔍 gambarById count: ${gambarById.length}');
        gambarSet.addAll(gambarById);

        // 4. Fetch semua id produk satu toko (id_toko/id_cabang parent)
        // lalu ambil gambarnya — bypass masalah RLS ilike
        final gambarCrossId = await _service
            .getGambarProdukByIdList(_cleanIdKatalog, _cleanIdCabang);
        debugPrint('🔍 gambarCrossId count: ${gambarCrossId.length}');
        gambarSet.addAll(gambarCrossId);
      }

      if (!mounted) return;

      setState(() {
        _produk = produkData;
        _gambarList = gambarSet.toList();
        _totalTerjual = totalTerjual;
        _transaksiList = transaksiList;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      debugPrint('ERROR _loadData DetailProdukTeknisi: $e');
    }
  }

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

  Future<void> _toggleStatus() async {
    if (_produk == null || _isSavingStatus) return;

    final statusSaat = (_produk!['status_produk'] ?? 'nonaktif').toString();
    final isAktifSaat = statusSaat == 'aktif';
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
        backgroundColor: ok ? const Color(0xFFE8A020) : Colors.redAccent,
      ),
    );
  }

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
                          if (stokSaat > 0) {
                            setSheet(() => stokSaat--);
                          }
                        },
                        child: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: const Color(0xFF101D35),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.remove,
                            color: Colors.white,
                            size: 22,
                          ),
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
                            color: const Color(0xFFE8A020),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.add,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE8A020),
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
                            child: CircularProgressIndicator(
                              color: Color(0xFFE8A020),
                            ),
                          ),
                        );

                        final ok = await _service.updateStok(
                          _cleanIdKatalog,
                          stokSaat,
                        );

                        if (mounted) Navigator.of(context).pop();

                        if (ok && mounted) {
                          setState(() => _produk!['stok'] = stokSaat);
                        }

                        scaffoldMsg.showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Stok berhasil diperbarui'
                                  : 'Gagal memperbarui stok',
                            ),
                            backgroundColor: ok
                                ? const Color(0xFFE8A020)
                                : Colors.redAccent,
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

  Widget _buildCarousel() {
    if (_gambarList.isEmpty) {
      return Container(
        height: 280,
        width: double.infinity,
        color: const Color(0xFF1A2236),
        child: const Icon(
          Icons.image_not_supported,
          color: Colors.white30,
          size: 50,
        ),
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
                color: const Color(0xFF1A2236),
                child: const Center(
                  child: Icon(
                    Icons.broken_image,
                    color: Colors.white30,
                    size: 50,
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${_currentPage + 1} / ${_gambarList.length}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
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
                    color: _currentPage == i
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
                Text(
                  label,
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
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

  Widget _buildTransaksiCard(Map<String, dynamic> item) {
    final transaksi = item['transaksi'] as Map<String, dynamic>? ?? {};
    final jumlah = item['jumlah'] as int? ?? 0;
    final harga = (item['harga_produk'] as num?)?.toDouble() ?? 0;
    final status = transaksi['status_servis']?.toString() ?? '-';
    final tanggal = _formatTanggal(transaksi['tanggal_order']?.toString());
    final skor = transaksi['skor_review'] as int?;
    final komentar = transaksi['komentar_review']?.toString();
    final gambarReview = transaksi['gambar_review']?.toString();
    final totalBayar = (transaksi['total_bayar'] as num?)?.toDouble() ?? 0;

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

    final fmt = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                tanggal,
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$jumlah unit × ${fmt.format(harga)}',
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
              Text(
                fmt.format(totalBayar),
                style: const TextStyle(
                  color: Color(0xFFE8A020),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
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
                Text(
                  '$skor/5',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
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
            if (gambarReview != null && gambarReview.isNotEmpty) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  gambarReview,
                  height: 100,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ],
          ] else ...[
            const SizedBox(height: 8),
            const Text(
              'Belum ada review',
              style: TextStyle(color: Colors.white24, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0A0E1A),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFE8A020)),
        ),
      );
    }

    if (_produk == null) {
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
              child: const Icon(
                Icons.arrow_back_ios_new,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
          title: const Text(
            'Detail Produk',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        body: const Center(
          child: Text(
            'Produk tidak ditemukan.',
            style: TextStyle(color: Colors.white54),
          ),
        ),
      );
    }

    final nama = (_produk!['nama_produk'] ?? '-').toString();
    final harga = _formatHarga(_produk!['estimasi_harga'] ?? _produk!['harga']);
    final stok = int.tryParse(_produk!['stok']?.toString() ?? '0') ?? 0;
    final garansi = (_produk!['garansi'] ?? '-').toString();
    final deskripsi = (_produk!['deskripsi'] ?? '-').toString();
    final spesifikasi = (_produk!['spesifikasi'] ?? '').toString();
    final status = (_produk!['status_produk'] ?? 'nonaktif').toString();
    final isAktif = status == 'aktif';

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
            child: const Icon(
              Icons.arrow_back_ios_new,
              color: Colors.white,
              size: 18,
            ),
          ),
        ),
        title: const Text(
          'Detail Produk',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            color: const Color(0xFF1A2236),
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            onSelected: (val) {
              if (val == 'edit_stok') _showEditStokSheet();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'edit_stok',
                child: Row(
                  children: [
                    Icon(Icons.edit_note, color: Color(0xFFE8A020), size: 18),
                    SizedBox(width: 8),
                    Text('Edit Stok', style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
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
                          horizontal: 12,
                          vertical: 4,
                        ),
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
                  Text(
                    harga,
                    style: const TextStyle(
                      color: Color(0xFFE8A020),
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A2236),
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
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isAktif
                                  ? 'Produk tersedia untuk dibeli'
                                  : 'Produk tidak tersedia',
                              style: TextStyle(
                                color: isAktif
                                    ? Colors.greenAccent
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
                                  color: Color(0xFFE8A020),
                                  strokeWidth: 2,
                                ),
                              )
                            : Switch(
                                value: isAktif,
                                onChanged: (_) => _toggleStatus(),
                                activeColor: const Color(0xFFE8A020),
                              ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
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
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A2236),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.shopping_bag_outlined,
                          color: Color(0xFFE8A020),
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total Terjual',
                              style: TextStyle(
                                color: Colors.white38,
                                fontSize: 11,
                              ),
                            ),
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
                  const Text(
                    'Deskripsi',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A2236),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      deskripsi.isNotEmpty ? deskripsi : 'Belum ada deskripsi.',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        height: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (spesifikasi.isNotEmpty) ...[
                    const Text(
                      'Spesifikasi',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A2236),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        spesifikasi,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          height: 1.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ] else
                    const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Riwayat Transaksi & Review',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8A020).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_transaksiList.length} transaksi',
                          style: const TextStyle(
                            color: Color(0xFFE8A020),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _transaksiList.isEmpty
                      ? Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A2236),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Text(
                              'Belum ada transaksi untuk produk ini',
                              style: TextStyle(color: Colors.white38),
                            ),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _transaksiList.length,
                          itemBuilder: (_, i) =>
                              _buildTransaksiCard(_transaksiList[i]),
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