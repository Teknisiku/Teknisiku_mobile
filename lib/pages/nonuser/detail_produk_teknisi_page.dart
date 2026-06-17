import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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

class _DetailProdukTeknisiPageState
    extends State<DetailProdukTeknisiPage> {
  final TeknisiKatalogService _service = TeknisiKatalogService();
  final PageController _pageController = PageController();

  Map<String, dynamic>? _produk;
  List<String> _gambarList = [];
  int _currentPage = 0;
  bool _isLoading = true;
  bool _isSavingStatus = false;

  @override
  void initState() {
    super.initState();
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

    final String cleanIdKatalog =
        widget.idKatalogProduk.replaceAll('"', '').trim();
    final String cleanIdCabang =
        widget.idCabang.replaceAll('"', '').trim();

    // Ambil list produk cabang lalu filter yang cocok
    final listProduk =
        await _service.getProdukByCabang(cleanIdCabang);
    final matched = listProduk.where((p) =>
        (p['id_katalog_produk'] ?? '').toString().replaceAll('"', '').trim() ==
        cleanIdKatalog).toList();

    // Gambar carousel dari tabel katalog_produk_gambar
    final gambarDariTabel =
        await _service.getGambarProduk(cleanIdKatalog);

    if (!mounted) return;
    setState(() {
      _produk = matched.isNotEmpty ? matched.first : null;

      // Bangun list gambar: utamakan dari tabel, fallback ke kolom gambar produk
      if (gambarDariTabel.isNotEmpty) {
        _gambarList = gambarDariTabel;
      } else {
        final fallback =
            (_produk?['gambar'] ?? _produk?['url_gambar'] ?? '')
                .toString();
        _gambarList = fallback.isNotEmpty ? [fallback] : [];
      }

      _isLoading = false;
    });
  }

  String _formatHarga(dynamic harga) {
    final val = double.tryParse(harga?.toString() ?? '0') ?? 0;
    return NumberFormat.currency(
            locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0)
        .format(val);
  }

  // Toggle status — hanya berlaku untuk cabang ini (by id_katalog_produk)
  Future<void> _toggleStatus() async {
    if (_produk == null || _isSavingStatus) return;

    final statusSaat =
        (_produk!['status_produk'] ?? 'nonaktif').toString();
    final isAktifSaat = statusSaat == 'aktif';
    final statusBaru = isAktifSaat ? 'nonaktif' : 'aktif';

    setState(() => _isSavingStatus = true);

    final ok = await _service.updateStatusProduk(
      widget.idKatalogProduk.replaceAll('"', '').trim(),
      statusBaru,
    );

    if (!mounted) return;

    if (ok) {
      setState(() => _produk!['status_produk'] = statusBaru);
    }
    setState(() => _isSavingStatus = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Status produk diubah ke $statusBaru (cabang ini)'
            : 'Gagal mengubah status produk'),
        backgroundColor:
            ok ? const Color(0xFFE8A020) : Colors.redAccent,
      ),
    );
  }

  // Bottom sheet edit stok
  void _showEditStokSheet() {
    if (_produk == null) return;
    int stokSaat =
        int.tryParse(_produk!['stok']?.toString() ?? '0') ?? 0;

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
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 30,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle bar
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const Text(
                    'Edit Stok Produk',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Perubahan stok hanya berlaku untuk cabang ini',
                    style:
                        TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                  const SizedBox(height: 28),

                  // Kontrol stok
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
                            fontWeight: FontWeight.bold),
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
                        backgroundColor: const Color(0xFFE8A020),
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () async {
                        Navigator.pop(context);
                        // Loading dialog
                        showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (_) => const Center(
                            child: CircularProgressIndicator(
                                color: Color(0xFFE8A020)),
                          ),
                        );

                        final ok = await _service.updateStok(
                          widget.idKatalogProduk
                              .replaceAll('"', '')
                              .trim(),
                          stokSaat,
                        );

                        if (mounted) Navigator.pop(context);

                        if (ok && mounted) {
                          setState(
                              () => _produk!['stok'] = stokSaat);
                        }

                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(ok
                                  ? 'Stok berhasil diperbarui'
                                  : 'Gagal memperbarui stok'),
                              backgroundColor: ok
                                  ? const Color(0xFFE8A020)
                                  : Colors.redAccent,
                            ),
                          );
                        }
                      },
                      child: const Text(
                        'Simpan Stok',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15),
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
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new,
                color: Colors.white, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Detail Produk',
              style: TextStyle(color: Colors.white)),
        ),
        body: const Center(
          child: Text('Produk tidak ditemukan.',
              style: TextStyle(color: Colors.white54)),
        ),
      );
    }

    final nama =
        (_produk!['nama_produk'] ?? '-').toString();
    final harga = _formatHarga(
        _produk!['estimasi_harga'] ?? _produk!['harga']);
    final stok =
        int.tryParse(_produk!['stok']?.toString() ?? '0') ?? 0;
    final garansi = (_produk!['garansi'] ?? '-').toString();
    final deskripsi = (_produk!['deskripsi'] ?? '-').toString();
    final status =
        (_produk!['status_produk'] ?? 'nonaktif').toString();
    final isAktif = status == 'aktif';

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: CustomScrollView(
        slivers: [
          // ── SliverAppBar dengan carousel gambar ──────────────
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: const Color(0xFF0A0E1A),
            leading: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Colors.black45,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back_ios_new,
                    color: Colors.white, size: 16),
              ),
            ),
            actions: [
              // Titik tiga — hanya Edit Stok (tidak ada hapus/tambah)
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert,
                    color: Colors.white),
                color: const Color(0xFF1A2236),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                onSelected: (val) {
                  if (val == 'edit_stok') _showEditStokSheet();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'edit_stok',
                    child: Row(children: [
                      Icon(Icons.edit_note,
                          color: Color(0xFFE8A020), size: 20),
                      SizedBox(width: 10),
                      Text('Edit Stok',
                          style: TextStyle(color: Colors.white)),
                    ]),
                  ),
                ],
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Carousel gambar
                  _gambarList.isEmpty
                      ? Container(
                          color: const Color(0xFF1A2236),
                          child: const Center(
                            child: Icon(
                                Icons.inventory_2_outlined,
                                color: Colors.white24,
                                size: 60),
                          ),
                        )
                      : PageView.builder(
                          controller: _pageController,
                          itemCount: _gambarList.length,
                          onPageChanged: (i) =>
                              setState(() => _currentPage = i),
                          itemBuilder: (_, i) => Image.network(
                            _gambarList[i],
                            fit: BoxFit.cover,
                            width: double.infinity,
                            errorBuilder: (_, __, ___) => Container(
                              color: const Color(0xFF1A2236),
                              child: const Icon(Icons.broken_image,
                                  color: Colors.white24, size: 60),
                            ),
                          ),
                        ),

                  // Counter kanan bawah
                  if (_gambarList.length > 1)
                    Positioned(
                      bottom: 14,
                      right: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_currentPage + 1}/${_gambarList.length}',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ),

                  // Dot indicator tengah bawah
                  if (_gambarList.length > 1)
                    Positioned(
                      bottom: 14,
                      left: 0,
                      right: 60,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          _gambarList.length,
                          (i) => AnimatedContainer(
                            duration:
                                const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(
                                horizontal: 3),
                            width: _currentPage == i ? 20 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: _currentPage == i
                                  ? const Color(0xFFE8A020)
                                  : Colors.white38,
                              borderRadius:
                                  BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ── Konten detail ────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nama + badge status
                  Row(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          nama,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: isAktif
                              ? Colors.green.withOpacity(0.15)
                              : Colors.grey.withOpacity(0.15),
                          borderRadius:
                              BorderRadius.circular(20),
                          border: Border.all(
                              color: isAktif
                                  ? Colors.green
                                  : Colors.grey),
                        ),
                        child: Text(
                          isAktif ? 'Aktif' : 'Nonaktif',
                          style: TextStyle(
                            color: isAktif
                                ? Colors.greenAccent
                                : Colors.white54,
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
                    harga,
                    style: const TextStyle(
                        color: Color(0xFFE8A020),
                        fontSize: 22,
                        fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 20),

                  // ── Toggle Status (cabang ini saja) ──────────
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A2236),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Status Produk (Cabang Ini)',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                isAktif
                                    ? 'Produk tersedia untuk dibeli'
                                    : 'Produk tidak tampil ke pelanggan',
                                style: TextStyle(
                                  color: isAktif
                                      ? Colors.greenAccent
                                      : Colors.white38,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _isSavingStatus
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFFE8A020),
                                ),
                              )
                            : Switch(
                                value: isAktif,
                                onChanged: (_) => _toggleStatus(),
                                activeColor:
                                    const Color(0xFFE8A020),
                              ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Stok & Garansi ───────────────────────────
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

                  const SizedBox(height: 24),

                  // ── Deskripsi ────────────────────────────────
                  const Text(
                    'Deskripsi',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A2236),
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

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2236),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFE8A020), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 11)),
                const SizedBox(height: 2),
                Text(value,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}