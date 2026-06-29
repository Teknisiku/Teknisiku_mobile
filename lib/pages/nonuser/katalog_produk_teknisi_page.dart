import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:teknisiku/pages/nonuser/detail_produk_teknisi_page.dart';
import 'package:teknisiku/service/teknisi_katalog_service.dart';

class TeknisiProdukPage extends StatefulWidget {
  final String idCabangTeknisi;

  const TeknisiProdukPage({super.key, required this.idCabangTeknisi});

  @override
  State<TeknisiProdukPage> createState() => _TeknisiProdukPageState();
}

class _TeknisiProdukPageState extends State<TeknisiProdukPage>
    with SingleTickerProviderStateMixin {
  final TeknisiKatalogService _service = TeknisiKatalogService();
  late TabController _tabController;

  List<Map<String, dynamic>> _produkList = [];
  List<Map<String, dynamic>> _filteredProdukList = [];
  bool _loadingProduk = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProdukTeknisi();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProdukTeknisi() async {
    if (!mounted) return;
    setState(() => _loadingProduk = true);

    try {
      final String cleanIdCabang = widget.idCabangTeknisi
          .replaceAll('"', '')
          .replaceAll("'", '')
          .trim();

      debugPrint('=== DEBUG UTAMA TEKNISI KATALOG ===');
      debugPrint('ID Cabang Mentah (Dari Widget): "${widget.idCabangTeknisi}"');
      debugPrint('ID Cabang Bersih (Hasil Trim) : "$cleanIdCabang"');
      debugPrint('====================================');

      if (cleanIdCabang.isEmpty ||
          cleanIdCabang.toLowerCase() == 'null' ||
          cleanIdCabang == '-') {
        debugPrint(
            '⚠️ Peringatan: Proses fetch dibatalkan karena ID Cabang tidak valid.');
        if (!mounted) return;
        setState(() {
          _produkList = [];
          _filteredProdukList = [];
          _loadingProduk = false;
        });
        return;
      }

      final data = await _service.getProdukByCabang(cleanIdCabang);
      debugPrint('✅ Berhasil menarik data! Jumlah item ditemukan: ${data.length}');

      if (!mounted) return;
      setState(() {
        _produkList = List<Map<String, dynamic>>.from(data);
        _filteredProdukList = List<Map<String, dynamic>>.from(_produkList);
        _loadingProduk = false;
      });

      if (_searchController.text.isNotEmpty) {
        _filterProduk(_searchController.text);
      }
    } catch (e) {
      debugPrint('❌ Terjadi Error di _loadProdukTeknisi: $e');
      if (!mounted) return;
      setState(() => _loadingProduk = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat produk: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _filterProduk(String query) {
    setState(() {
      _filteredProdukList = query.isEmpty
          ? List<Map<String, dynamic>>.from(_produkList)
          : _produkList.where((p) {
              final nama = (p['nama_produk'] ?? '').toString().toLowerCase();
              final desk = (p['deskripsi'] ?? '').toString().toLowerCase();
              return nama.contains(query.toLowerCase()) ||
                  desk.contains(query.toLowerCase());
            }).toList();
    });
  }

  String _formatHarga(dynamic harga) {
    final parsed = double.tryParse(harga?.toString() ?? '0') ?? 0;
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(parsed);
  }

  // ── FIX UTAMA: Simpan stok + status secara atomik ─────────────────────
  Future<void> _simpanStok(String idKatalog, int stokBaru) async {
    if (!mounted) return;
    final scaffoldMsg = ScaffoldMessenger.of(context);

    // Tampilkan loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: Color(0xFFE8A020)),
      ),
    );

    // Tentukan status berdasarkan stok
    final String statusBaru = stokBaru == 0 ? 'nonaktif' : 'aktif';

    // Jalankan update stok dan status BERSAMAAN (parallel)
    bool okStok = false;
    bool okStatus = false;

    try {
      final results = await Future.wait([
        _service.updateStok(idKatalog, stokBaru),
        _service.updateStatusProduk(idKatalog, statusBaru),
      ]);
      okStok = results[0] as bool;
      okStatus = results[1] as bool;
      debugPrint('🔧 updateStok=$okStok, updateStatus "$statusBaru"=$okStatus');
    } catch (e) {
      debugPrint('❌ Error _simpanStok: $e');
    }

    if (!mounted) return;
    Navigator.of(context).pop(); // tutup loading

    // Update state lokal jika stok berhasil diupdate
    if (okStok) {
      setState(() {
        // Update di _produkList
        for (int i = 0; i < _produkList.length; i++) {
          if (_produkList[i]['id_katalog_produk']?.toString() == idKatalog) {
            final updated = Map<String, dynamic>.from(_produkList[i]);
            updated['stok'] = stokBaru;
            // Update status lokal — pakai statusBaru yang sudah ditentukan
            // Ini memastikan UI langsung berubah tanpa perlu reload
            updated['status_produk'] = statusBaru;
            _produkList[i] = updated;
            break;
          }
        }
        // Rebuild filteredList dari produkList yang sudah diupdate
        _filteredProdukList = List<Map<String, dynamic>>.from(_produkList);
        if (_searchController.text.isNotEmpty) {
          _filterProduk(_searchController.text);
        }
      });
    }

    // Snackbar feedback
    final String pesan;
    if (!okStok) {
      pesan = 'Gagal memperbarui stok';
    } else if (stokBaru == 0) {
      pesan = 'Stok diperbarui. Produk otomatis dinonaktifkan.';
    } else {
      pesan = 'Stok diperbarui. Produk otomatis diaktifkan.';
    }

    scaffoldMsg.showSnackBar(
      SnackBar(
        content: Text(pesan),
        backgroundColor: okStok ? const Color(0xFFE8A020) : Colors.redAccent,
      ),
    );
  }

  void _showEditStokSheet(Map<String, dynamic> produk) {
    final String idKatalog = (produk['id_katalog_produk'] ?? '').toString();

    // ValueNotifier agar nilai stok selalu terkini saat Simpan ditekan
    final stokNotifier = ValueNotifier<int>(
      int.tryParse(produk['stok']?.toString() ?? '0') ?? 0,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0A192F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return ValueListenableBuilder<int>(
          valueListenable: stokNotifier,
          builder: (ctx, stokSaat, __) {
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
                          if (stokNotifier.value > 0) {
                            stokNotifier.value--;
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
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 28),
                      GestureDetector(
                        onTap: () => stokNotifier.value++,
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
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        // Ambil nilai TERKINI dari notifier sebelum dispose
                        final int stokBaru = stokNotifier.value;
                        debugPrint(
                            '🔧 Tombol Simpan: id=$idKatalog, stokBaru=$stokBaru');

                        // Tutup sheet dulu
                        Navigator.of(sheetCtx).pop();

                        // Dispose notifier setelah sheet ditutup
                        stokNotifier.dispose();

                        // Panggil fungsi simpan
                        await _simpanStok(idKatalog, stokBaru);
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

  void _goToDetail(Map<String, dynamic> produk) {
    final String idKatalog = (produk['id_katalog_produk'] ?? '').toString();
    final String idCabang = widget.idCabangTeknisi
        .replaceAll('"', '')
        .replaceAll("'", '')
        .trim();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailProdukTeknisiPage(
          idKatalogProduk: idKatalog,
          idCabang: idCabang,
        ),
      ),
    ).then((_) {
      // Reload setelah kembali dari detail untuk sinkronisasi
      _loadProdukTeknisi();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E1A),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        title: const Text(
          'Item & Layanan',
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadProdukTeknisi,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFE8A020),
          labelColor: const Color(0xFFE8A020),
          unselectedLabelColor: Colors.white38,
          tabs: const [
            Tab(text: 'Produk'),
            Tab(text: 'Jasa'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ── TAB PRODUK ──────────────────────────────────────────────
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: _filterProduk,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Cari produk di cabang Anda...',
                    hintStyle: const TextStyle(color: Colors.white38),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Color(0xFFE8A020),
                    ),
                    filled: true,
                    fillColor: const Color(0xFF151D30),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _loadingProduk
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFFE8A020),
                          ),
                        )
                      : _filteredProdukList.isEmpty
                          ? Center(
                              child: SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.inventory_2_outlined,
                                      color: Colors.white24,
                                      size: 48,
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Produk tidak ditemukan\natau cabang belum memiliki produk.',
                                      textAlign: TextAlign.center,
                                      style:
                                          TextStyle(color: Colors.white38),
                                    ),
                                    const SizedBox(height: 16),
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF151D30),
                                      ),
                                      onPressed: _loadProdukTeknisi,
                                      icon: const Icon(Icons.refresh,
                                          color: Color(0xFFE8A020),
                                          size: 16),
                                      label: const Text('Muat Ulang',
                                          style: TextStyle(
                                              color: Colors.white)),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _loadProdukTeknisi,
                              color: const Color(0xFFE8A020),
                              child: ListView.separated(
                                itemCount: _filteredProdukList.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (_, i) {
                                  final p = _filteredProdukList[i];
                                  return _ProdukCardTeknisi(
                                    produk: p,
                                    hargaFormatted: _formatHarga(
                                      p['estimasi_harga'] ?? p['harga'] ?? 0,
                                    ),
                                    onTap: () => _goToDetail(p),
                                    onEditStok: () => _showEditStokSheet(p),
                                  );
                                },
                              ),
                            ),
                ),
              ],
            ),
          ),

          // ── TAB JASA ────────────────────────────────────────────────
          const Center(
            child: Text(
              'Daftar Jasa / Layanan',
              style: TextStyle(color: Colors.white38, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProdukCardTeknisi extends StatelessWidget {
  final Map<String, dynamic> produk;
  final String hargaFormatted;
  final VoidCallback onTap;
  final VoidCallback onEditStok;

  const _ProdukCardTeknisi({
    required this.produk,
    required this.hargaFormatted,
    required this.onTap,
    required this.onEditStok,
  });

  @override
  Widget build(BuildContext context) {
    final String nama = (produk['nama_produk'] ?? 'Produk').toString();
    final String deskripsi =
        (produk['deskripsi'] ?? produk['kategori'] ?? '-').toString();
    final String garansi = (produk['garansi'] ?? '-').toString();
    final int stok = int.tryParse(produk['stok']?.toString() ?? '0') ?? 0;
    final bool isAktif =
        (produk['status_produk'] ?? '').toString().toLowerCase() == 'aktif';
    final String urlGambar =
        (produk['url_gambar'] ?? produk['gambar'] ?? '').toString();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF151D30),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.04)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: urlGambar.isNotEmpty
                  ? Image.network(
                      urlGambar,
                      width: 85,
                      height: 85,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _imgPlaceholder(),
                    )
                  : _imgPlaceholder(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nama,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: isAktif
                                    ? Colors.green.withOpacity(0.15)
                                    : Colors.grey.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color:
                                      isAktif ? Colors.green : Colors.grey,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                isAktif ? 'Aktif' : 'Nonaktif',
                                style: TextStyle(
                                  color: isAktif
                                      ? Colors.greenAccent
                                      : Colors.white54,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(
                          Icons.more_vert,
                          color: Colors.white54,
                          size: 20,
                        ),
                        color: const Color(0xFF1A2236),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        onSelected: (val) {
                          if (val == 'edit_stok') onEditStok();
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'edit_stok',
                            child: Row(
                              children: [
                                Icon(Icons.edit_note,
                                    color: Color(0xFFE8A020), size: 20),
                                SizedBox(width: 8),
                                Text('Edit Stok',
                                    style: TextStyle(color: Colors.white)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    deskripsi,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        hargaFormatted,
                        style: const TextStyle(
                          color: Color(0xFFE8A020),
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: stok > 0
                              ? const Color(0xFF0A3D62)
                              : Colors.red.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: stok > 0
                                ? const Color(0xFF1A8FE3)
                                : Colors.redAccent,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 13,
                              color: stok > 0
                                  ? const Color(0xFF1A8FE3)
                                  : Colors.redAccent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Stok: $stok',
                              style: TextStyle(
                                color: stok > 0
                                    ? const Color(0xFF1A8FE3)
                                    : Colors.redAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Garansi: $garansi',
                    style: const TextStyle(
                        color: Colors.white38, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
        width: 85,
        height: 85,
        decoration: BoxDecoration(
          color: const Color(0xFF0A0E1A),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.image_not_supported,
          color: Colors.white24,
          size: 28,
        ),
      );
}