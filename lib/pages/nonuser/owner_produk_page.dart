import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:teknisiku/models/katalog_produk_model.dart';
import 'package:teknisiku/pages/nonuser/owner_produk_detail_page.dart';
import 'package:teknisiku/pages/nonuser/owner_produk_edit_page.dart';
import 'package:teknisiku/service/katalog_produk_service.dart';

class OwnerProdukPage extends StatefulWidget {
  const OwnerProdukPage({super.key});

  @override
  State<OwnerProdukPage> createState() => _OwnerProdukPageState();
}

class _OwnerProdukPageState extends State<OwnerProdukPage> {
  final KatalogProdukService _service = KatalogProdukService();

  List<Map<String, dynamic>> _cabangList = [];
  String? _selectedCabangId;
  List<KatalogProdukModel> _produkList = [];
  List<KatalogProdukModel> _filteredProdukList = [];

  bool _loadingCabang = true;
  bool _loadingProduk = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadInitialCabang();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialCabang() async {
    try {
      final data = await _service.getCabangOwner();
      if (!mounted) return;
      
      setState(() {
        _cabangList = data;
        _loadingCabang = false;

        if (_cabangList.isNotEmpty) {
          // 1. Cek apakah _selectedCabangId saat ini masih valid di list yang baru dimuat
          bool idMasihValid = _cabangList.any(
            (cabang) => cabang['id_cabang']?.toString() == _selectedCabangId,
          );

          // 2. Jika ID sudah tidak valid atau masih null, baru kita arahkan ke cabang pertama
          if (!idMasihValid) {
            _selectedCabangId = _cabangList.first['id_cabang']?.toString();
          }

          // 3. Muat ulang data produk berdasarkan ID cabang yang sudah diproteksi aman
          if (_selectedCabangId != null) {
            _loadProduk(_selectedCabangId!);
          }
        } else {
          // Jika list cabang kosong dari server, reset selection
          _selectedCabangId = null;
          _produkList = [];
          _filteredProdukList = [];
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingCabang = false);
    }
  }

  Future<void> _loadProduk(String idCabang) async {
    if (!mounted) return;
    setState(() {
      _loadingProduk = true;
      _searchController.clear();
    });

    try {
      final data = await _service.getProdukByCabang(idCabang);
      if (!mounted) return;
      setState(() {
        _produkList = data;
        _filteredProdukList = data;
        _loadingProduk = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingProduk = false);
    }
  }

  void _filterProduk(String query) {
    setState(() {
      _filteredProdukList = query.isEmpty
          ? _produkList
          : _produkList
              .where((p) =>
                  p.namaProduk.toLowerCase().contains(query.toLowerCase()) ||
                  p.deskripsi.toLowerCase().contains(query.toLowerCase()))
              .toList();
    });
  }

  void _onCabangChanged(String? idCabang) {
    if (idCabang == null || idCabang == _selectedCabangId) return;
    setState(() {
      _selectedCabangId = idCabang;
      _produkList = [];
      _filteredProdukList = [];
    });
    _loadProduk(idCabang);
  }

  String _formatHarga(double harga) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(harga);
  }

  Future<void> _goToEditPage({KatalogProdukModel? produk}) async {
    if (_selectedCabangId == null) return;
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OwnerProdukEditPage(
          service: _service,
          idCabang: _selectedCabangId!,
          produk: produk,
        ),
      ),
    );
    if (result == true && mounted && _selectedCabangId != null) {
      _loadProduk(_selectedCabangId!);
    }
  }

  void _goToDetailPage(KatalogProdukModel produk) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OwnerProdukDetailPage(
          produk: produk,
          service: _service,
          idCabang: _selectedCabangId!,
          onRefresh: () => _loadProduk(_selectedCabangId!),
        ),
      ),
    );
  }

  void _confirmHapus(KatalogProdukModel produk) {
    final idCabang = _selectedCabangId;
    if (idCabang == null) return;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1A2236),
        title: const Text(
          'Hapus Produk',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Yakin ingin menghapus "${produk.namaProduk}"?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Batal',
              style: TextStyle(color: Colors.white54),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(dialogContext);

              final ok =
                  await _service.hapusProduk(produk.idKatalogProduk);

              if (!mounted) return;

              if (ok) {
                await _loadProduk(idCabang);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Produk berhasil dihapus'),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Gagal menghapus produk'),
                    backgroundColor: Colors.redAccent,
                  ),
                );
              }
            },
            child: const Text('Hapus'),
          ),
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
        title: const Text(
          'Layanan Produk',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      floatingActionButton: _selectedCabangId != null
          ? FloatingActionButton.extended(
              backgroundColor: const Color(0xFFE8A020),
              onPressed: () => _goToEditPage(),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text(
                'Tambah Produk',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
            )
          : null,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),

            // Dropdown Cabang
            _loadingCabang
                ? const Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFFE8A020)),
                  )
                : Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A2236),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedCabangId,
                        dropdownColor: const Color(0xFF1A2236),
                        isExpanded: true,
                        hint: const Text(
                          'Pilih Cabang',
                          style: TextStyle(color: Colors.white54),
                        ),
                        icon: const Icon(
                          Icons.keyboard_arrow_down,
                          color: Color(0xFFE8A020),
                        ),
                        items: _cabangList.map((cabang) {
                          return DropdownMenuItem<String>(
                            value: cabang['id_cabang']?.toString(),
                            child: Text(
                              cabang['nama_cabang']?.toString() ??
                                  'Tanpa Nama',
                              style:
                                  const TextStyle(color: Colors.white),
                            ),
                          );
                        }).toList(),
                        onChanged: _onCabangChanged,
                      ),
                    ),
                  ),

            const SizedBox(height: 12),

            // Search bar
            if (_selectedCabangId != null) ...[
              TextField(
                controller: _searchController,
                onChanged: _filterProduk,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Cari katalog produk...',
                  hintStyle: const TextStyle(color: Colors.white38),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Color(0xFFE8A020),
                  ),
                  filled: true,
                  fillColor: const Color(0xFF1A2236),
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Konten
            if (_selectedCabangId == null)
              const Expanded(
                child: Center(
                  child: Text(
                    'Pilih cabang untuk melihat produk',
                    style: TextStyle(color: Colors.white38),
                  ),
                ),
              )
            else ...[
              const Text(
                'Katalog Produk',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loadingProduk
                    ? const Center(
                        child: CircularProgressIndicator(
                            color: Color(0xFFE8A020)),
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          if (_selectedCabangId != null) {
                            await _loadProduk(_selectedCabangId!);
                          }
                        },
                        color: const Color(0xFFE8A020),
                        child: _filteredProdukList.isEmpty
                            ? ListView(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                children: [
                                  SizedBox(
                                    height: MediaQuery.of(context)
                                            .size
                                            .height *
                                        0.2,
                                  ),
                                  const Center(
                                    child: Text(
                                      'Produk tidak ditemukan',
                                      style: TextStyle(
                                          color: Colors.white38),
                                    ),
                                  ),
                                ],
                              )
                            : ListView.separated(
                                itemCount: _filteredProdukList.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (_, i) {
                                  final p = _filteredProdukList[i];
                                  return _ProdukCard(
                                    produk: p,
                                    hargaFormatted:
                                        _formatHarga(p.estimasiHarga),
                                    onTap: () => _goToDetailPage(p),
                                    onEdit: () =>
                                        _goToEditPage(produk: p),
                                    onHapus: () => _confirmHapus(p),
                                  );
                                },
                              ),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Card Produk ──────────────────────────────────────────────
class _ProdukCard extends StatelessWidget {
  final KatalogProdukModel produk;
  final String hargaFormatted;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onHapus;

  const _ProdukCard({
    required this.produk,
    required this.hargaFormatted,
    required this.onTap,
    required this.onEdit,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    final isAktif = produk.statusProduk.toLowerCase() == 'aktif';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A2236),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.only(
            left: 12, top: 12, bottom: 12, right: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: produk.gambar.isNotEmpty
                  ? Image.network(
                      produk.gambar,
                      width: 75,
                      height: 75,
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
                              produk.namaProduk,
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
                                    ? Colors.green.withOpacity(0.2)
                                    : Colors.grey.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: isAktif
                                      ? Colors.green
                                      : Colors.grey,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                isAktif ? 'Aktif' : 'Nonaktif',
                                style: TextStyle(
                                  color: isAktif
                                      ? Colors.greenAccent
                                      : Colors.white70,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Kebab menu
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert,
                            color: Colors.white70),
                        color: const Color(0xFF1A2236),
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        onSelected: (value) {
                          if (value == 'edit') {
                            onEdit();
                          } else if (value == 'hapus') {
                            onHapus();
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit,
                                    color: Color(0xFFE8A020), size: 18),
                                SizedBox(width: 8),
                                Text('Edit',
                                    style: TextStyle(
                                        color: Colors.white)),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'hapus',
                            child: Row(
                              children: [
                                Icon(Icons.delete,
                                    color: Colors.redAccent, size: 18),
                                SizedBox(width: 8),
                                Text('Hapus',
                                    style: TextStyle(
                                        color: Colors.white)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Text(
                      produk.deskripsi,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white54, fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    hargaFormatted,
                    style: const TextStyle(
                      color: Color(0xFFE8A020),
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Stok: ${produk.stok}  •  Garansi: ${produk.garansi}',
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
        width: 75,
        height: 75,
        color: const Color(0xFF0A0E1A),
        child: const Icon(
          Icons.image_not_supported,
          color: Colors.white24,
          size: 28,
        ),
      );
}