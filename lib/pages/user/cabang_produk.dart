import 'dart:async';
import 'package:flutter/material.dart';
import 'package:teknisiku/pages/user/cabang_produk_detail.dart';
import 'package:teknisiku/service/cabang_service.dart';

class CabangKomponenTab extends StatefulWidget {
  final String idCabang;
  final Map<String, dynamic>? selectedDevice;
  final VoidCallback onSelectDevice;

  const CabangKomponenTab({
    super.key,
    required this.idCabang,
    this.selectedDevice,
    required this.onSelectDevice,
  });

  @override
  State<CabangKomponenTab> createState() => _CabangKomponenTabState();
}

class _CabangKomponenTabState extends State<CabangKomponenTab> {
  final CabangService _cabangService = CabangService();
  late Future<List<Map<String, dynamic>>> _futureProduk;

  final TextEditingController _searchController = TextEditingController();
  final List<String> _filterOptions = ['Semua', 'Tersedia', 'Termurah', 'Termahal'];
  String _selectedFilter = 'Semua';
  String _searchQuery = '';
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _futureProduk = _cabangService.getKatalogProdukWithReviews(widget.idCabang);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onSearch(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() => _searchQuery = value);
      }
    });
  }

  List<Map<String, dynamic>> _applyFilter(List<Map<String, dynamic>> daftar) {
    List<Map<String, dynamic>> result = List.from(daftar);

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result.where((p) {
        final nama = (p['nama_produk'] ?? '').toString().toLowerCase();
        final deskripsi = (p['deskripsi'] ?? '').toString().toLowerCase();
        return nama.contains(q) || deskripsi.contains(q);
      }).toList();
    }

    switch (_selectedFilter) {
      case 'Tersedia':
        result = result.where((p) {
          final stok = int.tryParse((p['stok'] ?? '0').toString()) ?? 0;
          return stok > 0;
        }).toList();
        break;
      case 'Termurah':
        result.sort((a, b) => ((a['estimasi_harga'] ?? 0) as num)
            .compareTo((b['estimasi_harga'] ?? 0) as num));
        break;
      case 'Termahal':
        result.sort((a, b) => ((b['estimasi_harga'] ?? 0) as num)
            .compareTo((a['estimasi_harga'] ?? 0) as num));
        break;
    }

    return result;
  }

  void _navigateToDetail(Map<String, dynamic> produk) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CabangProdukDetailPage(produk: produk),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // _buildDeviceSelector(),
        // const SizedBox(height: 10),
        const Text(
          "Katalog Produk",
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        _buildSearchBar(),
        const SizedBox(height: 12),
        _buildFilterChips(),
        const SizedBox(height: 16),
        _buildProdukGrid(),
      ],
    );
  }

  Widget _buildDeviceSelector() {
    final bool hasDevice = widget.selectedDevice != null;
    return InkWell(
      onTap: widget.onSelectDevice,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            Icon(
              hasDevice ? Icons.laptop_mac : Icons.add_to_queue,
              color: hasDevice ? const Color(0xFFFF8C00) : Colors.white38,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasDevice ? widget.selectedDevice!['nama'] : "Pilih Perangkat Anda",
                    style: TextStyle(
                      color: hasDevice ? Colors.white : Colors.white54,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    hasDevice
                        ? "${widget.selectedDevice!['merk']} - ${widget.selectedDevice!['model']}"
                        : "Sesuaikan komponen dengan perangkat anda",
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 45,
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: "Cari komponen atau produk...",
          hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
          prefixIcon: const Icon(Icons.search, color: Colors.grey, size: 20),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    _searchQuery = '';
                    setState(() {});
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
        onChanged: _onSearch,
      ),
    );
  }

  Widget _buildFilterChips() {
    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _filterOptions.length,
        itemBuilder: (context, index) {
          final filter = _filterOptions[index];
          final isSelected = _selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: InkWell(
              onTap: () => setState(() => _selectedFilter = filter),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF1E6AFB) : const Color(0xFF0A192F),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: isSelected ? Colors.transparent : Colors.white12),
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.grey,
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProdukGrid() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _futureProduk,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFFFF8C00)),
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text("Error: ${snapshot.error}",
                  style: const TextStyle(color: Colors.white)),
            ),
          );
        }

        final daftarProduk = snapshot.data ?? [];
        final filtered = _applyFilter(daftarProduk);

        if (filtered.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Text("Produk tidak ditemukan",
                  style: TextStyle(color: Colors.white38, fontSize: 14)),
            ),
          );
        }

        List<Widget> gridRows = [];
        for (int i = 0; i < filtered.length; i += 2) {
          final produk1 = filtered[i];
          final hasSecond = i + 1 < filtered.length;
          final produk2 = hasSecond ? filtered[i + 1] : null;

          gridRows.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _ProdukCard(
                    produk: produk1,
                    onTap: () => _navigateToDetail(produk1),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: produk2 != null
                      ? _ProdukCard(
                          produk: produk2,
                          onTap: () => _navigateToDetail(produk2),
                        )
                      : const SizedBox(),
                ),
              ],
            ),
          );

          if (i + 2 < filtered.length) {
            gridRows.add(const SizedBox(height: 12));
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: gridRows,
        );
      },
    );
  }
}

class _ProdukCard extends StatelessWidget {
  final Map<String, dynamic> produk;
  final VoidCallback onTap;

  const _ProdukCard({
    required this.produk,
    required this.onTap,
  });

  String _formatRibuan(String rawPrice) {
    if (rawPrice == '0' || rawPrice.isEmpty) return 'Harga bervariasi';
    String clean = rawPrice.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.isEmpty) return rawPrice;

    StringBuffer buffer = StringBuffer();
    int length = clean.length;
    for (int i = 0; i < length; i++) {
      buffer.write(clean[i]);
      int remaining = length - i - 1;
      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
    }
    return 'Rp ${buffer.toString()}';
  }

  @override
  Widget build(BuildContext context) {
    final nama = produk['nama_produk'] ?? 'Produk';
    final imageUrl = (produk['gambar'] ?? '').toString();
    final deskripsi = (produk['deskripsi'] ?? '').toString();
    final harga = (produk['estimasi_harga'] ?? '0').toString();
    final stok = int.tryParse((produk['stok'] ?? '0').toString()) ?? 0;
    final isTersedia = stok > 0;
    final ratingStr = produk['rating']?.toString() ?? '';
    final reviewCount = produk['review_count'] as int? ?? 0;
    final ratingDisplay = ratingStr.isNotEmpty && ratingStr != '0' ? ratingStr : '-';

    const double fontSizeDeskripsi = 10.5;
    const double lineHeightDeskripsi = 1.3;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF111E33),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white10, width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1.0,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: double.infinity,
                      height: double.infinity,
                      color: const Color(0xFF1C2D47),
                      child: (imageUrl.isNotEmpty && imageUrl.startsWith('http'))
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => _placeholder(),
                            )
                          : _placeholder(),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isTersedia
                            ? Colors.green.withOpacity(0.9)
                            : Colors.red.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isTersedia ? "Stok: $stok" : "Habis",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.only(top: 8, left: 2, right: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Color(0xFFFF8C00), size: 15),
                      const SizedBox(width: 2),
                      Text(
                        ratingDisplay,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (reviewCount > 0)
                        Flexible(
                          child: Text(
                            "  •  $reviewCount review",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white38, fontSize: 10),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  Text(
                    nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),

                  SizedBox(
                    height: fontSizeDeskripsi * lineHeightDeskripsi * 3,
                    child: Text(
                      deskripsi.isNotEmpty ? deskripsi : 'Tidak ada deskripsi produk.',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: fontSizeDeskripsi,
                        height: lineHeightDeskripsi,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Harga',
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        harga != '0' ? _formatRibuan(harga) : 'Harga bervariasi',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFFF8C00),
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: const Color(0xFF1C2333),
      child: const Icon(Icons.memory, color: Colors.white24, size: 32),
    );
  }
}
