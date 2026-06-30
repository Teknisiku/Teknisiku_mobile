import 'dart:async';
import 'package:flutter/material.dart';
import 'package:teknisiku/pages/user/cabang_jasa_detail.dart';
import 'package:teknisiku/service/cabang_service.dart';

class CabangJasaTab extends StatefulWidget {
  final String idCabang;
  final Map<String, dynamic>? selectedDevice;
  final VoidCallback onSelectDevice;

  const CabangJasaTab({
    super.key,
    required this.idCabang,
    this.selectedDevice,
    required this.onSelectDevice,
  });

  @override
  State<CabangJasaTab> createState() => _CabangJasaTabState();
}

class _CabangJasaTabState extends State<CabangJasaTab> {
  final CabangService _cabangService = CabangService();
  late Future<List<Map<String, dynamic>>> _futureJasa;

  final TextEditingController _searchController = TextEditingController();
  final List<String> _filterOptions = ['Semua', 'Rekomendasi', 'Termurah', 'Terbaik'];
  String _selectedFilter = 'Semua';
  String _searchQuery = '';
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _futureJasa = _cabangService.getKatalogJasaWithReviews(widget.idCabang);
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
      result = result.where((j) {
        final nama = (j['nama_layanan'] ?? '').toString().toLowerCase();
        final deskripsi = (j['deskripsi'] ?? '').toString().toLowerCase();
        return nama.contains(q) || deskripsi.contains(q);
      }).toList();
    }

    switch (_selectedFilter) {
      case 'Rekomendasi':
        result = result.where((j) => j['status_jasa'] == 'rekomendasi').toList();
        break;
      case 'Termurah':
        result.sort((a, b) => ((a['estimasi_harga'] ?? 0) as num)
            .compareTo((b['estimasi_harga'] ?? 0) as num));
        break;
      case 'Terbaik':
        result.sort((a, b) {
          final ra = double.tryParse((a['rating'] ?? '0').toString()) ?? 0;
          final rb = double.tryParse((b['rating'] ?? '0').toString()) ?? 0;
          return rb.compareTo(ra);
        });
        break;
    }

    return result;
  }

  // Fungsi navigasi ke halaman detail
  void _navigateToDetail(Map<String, dynamic> jasa) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CabangJasaDetailPage(
          jasa: jasa,
          idCabang: widget.idCabang,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // _buildDeviceSelector(),
        // const SizedBox(height: 20),
        const Text(
          "Layanan Jasa",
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
        _buildJasaGrid(), // Di sinilah keajaiban responsive min-container terjadi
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
                        : "Beritahu teknisi perangkat apa yang bermasalah",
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
          hintText: "Cari layanan jasa...",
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

  // SOLUSI UTAMA: Mengganti GridView dengan Chunked Rows (Min-Container)
  Widget _buildJasaGrid() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _futureJasa,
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

        final daftarJasa = snapshot.data ?? [];
        final filtered = _applyFilter(daftarJasa);

        if (filtered.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Text("Layanan tidak ditemukan",
                  style: TextStyle(color: Colors.white38, fontSize: 14)),
            ),
          );
        }

        // Membagi data list menjadi pasang-pasangan isi 2 (2 Kolom)
        List<Widget> gridRows = [];
        for (int i = 0; i < filtered.length; i += 2) {
          final jasa1 = filtered[i];
          final hasSecond = i + 1 < filtered.length;
          final jasa2 = hasSecond ? filtered[i + 1] : null;

          gridRows.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start, // Kartu sejajar atas
              children: [
                Expanded(
                  child: _JasaCard(
                    jasa: jasa1,
                    onTap: () => _navigateToDetail(jasa1),
                  ),
                ),
                const SizedBox(width: 12), // Jarak horizontal antar kartu
                Expanded(
                  child: jasa2 != null
                      ? _JasaCard(
                          jasa: jasa2,
                          onTap: () => _navigateToDetail(jasa2),
                        )
                      : const SizedBox(), // Spacer transparan jika total data ganjil
                ),
              ],
            ),
          );

          // Jarak vertikal antar baris kartu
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

class _JasaCard extends StatelessWidget {
  final Map<String, dynamic> jasa;
  final VoidCallback onTap;

  const _JasaCard({
    required this.jasa,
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
    final nama = jasa['nama_layanan'] ?? 'Layanan Tanpa Nama';
    final imageUrl = (jasa['gambar_jasa'] ?? jasa['gambar'] ?? '').toString();
    final deskripsi = (jasa['deskripsi'] ?? '').toString();
    final price = (jasa['estimasi_harga'] ?? '0').toString();
    final ratingStr = jasa['rating']?.toString() ?? '';
    final reviewCount = jasa['review_count'] as int? ?? 0;
    final ratingDisplay = ratingStr.isNotEmpty && ratingStr != '0' ? ratingStr : '-';

    // Konfigurasi tinggi deskripsi yang presisi & terkunci rata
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
          mainAxisSize: MainAxisSize.min, // Berperan sebagai min-container (hanya memakan space sesuai isi kontainer)
          children: [
            // Gambar Kotak Sempurna (1:1) + Rounded Corners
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
                  // Tombol Favorit
                  // Positioned(
                  //   top: 6,
                  //   left: 6,
                  //   child: Container(
                  //     padding: const EdgeInsets.all(6),
                  //     decoration: BoxDecoration(
                  //       color: const Color(0xFF0F1B2D).withOpacity(0.6),
                  //       shape: BoxShape.circle,
                  //     ),
                  //     child: const Icon(Icons.favorite_border, color: Colors.white, size: 15),
                  //   ),
                  // ),
                  // Badge Status
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE74C3C).withOpacity(0.9), 
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 4,
                            height: 4,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            "Tersedia",
                            style: TextStyle(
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
            
            // Area Informasi Detail Kartu (Tinggi Otomatis Menyesuaikan Secara Fleksibel)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 2, right: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Baris Rating / Review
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
                  
                  // 2. Judul Nama Layanan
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
                  
                  // 3. Deskripsi Layanan (DIKUNCI SELALU FIX SEUKURAN 3 BARIS)
                  SizedBox(
                    height: fontSizeDeskripsi * lineHeightDeskripsi * 3, 
                    child: Text(
                      deskripsi.isNotEmpty ? deskripsi : 'Tidak ada deskripsi layanan.',
                      maxLines: 3, 
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white54, 
                        fontSize: fontSizeDeskripsi,
                        height: lineHeightDeskripsi,
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 12), // Jarak konsisten sebelum blok harga
                  
                  // 4. Struktur Blok Harga (Breakline)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Estimasi Harga',
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        price != '0' ? _formatRibuan(price) : 'Harga bervariasi',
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
      child: const Icon(Icons.build_circle_outlined, color: Colors.white24, size: 32),
    );
  }
}