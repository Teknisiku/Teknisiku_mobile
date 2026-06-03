import 'package:flutter/material.dart';
import '../../../service/favorit_service.dart'; // Pastikan path ini sesuai dengan struktur project kamu

class FavoritPage extends StatefulWidget {
  const FavoritPage({super.key});

  @override
  State<FavoritPage> createState() => _FavoritPageState();
}

class _FavoritPageState extends State<FavoritPage> {
  final FavoritService _service = FavoritService();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _allFavorit = [];
  List<Map<String, dynamic>> _filteredFavorit = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFavorit();
  }

  Future<void> _loadFavorit() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final data = await _service.getFavoritSaya();

    if (mounted) {
      setState(() {
        _allFavorit = data;
        _filteredFavorit = data;
        _isLoading = false;
      });
    }
  }

  void _onSearch(String value) {
    setState(() {
      if (value.isEmpty) {
        _filteredFavorit = _allFavorit;
      } else {
        final query = value.toLowerCase();
        _filteredFavorit = _allFavorit.where((item) {
          final namaCabang = (item['nama_cabang'] ?? '').toString().toLowerCase();
          return namaCabang.contains(query);
        }).toList();
      }
    });
  }

  Future<void> _hapusFavorit(Map<String, dynamic> item, int index) async {
    final idCabang = item['id_cabang']?.toString() ?? '';
    if (idCabang.isEmpty) return;

    final berhasil = await _service.hapusFavorit(idCabang);

    if (berhasil && mounted) {
      setState(() {
        _filteredFavorit.removeAt(index);
        _allFavorit.removeWhere((e) => (e['id_cabang']?.toString() ?? '') == idCabang);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cabang dihapus dari favorit'),
          backgroundColor: Color(0xFF0A192F),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            const SizedBox(height: 8),
            _buildSearchBar(),
            const SizedBox(height: 16),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Color(0xFF1E6AFB)),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadFavorit,
                      color: const Color(0xFF1E6AFB),
                      child: _filteredFavorit.isEmpty
                          ? _buildEmpty()
                          : GridView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 12, // Jarak horizontal antar kartu
                                mainAxisSpacing: 12,  // Jarak vertikal antar kartu
                                childAspectRatio: 0.71, // Rasio disesuaikan sedikit agar muat dengan chip
                              ),
                              itemCount: _filteredFavorit.length,
                              itemBuilder: (context, index) {
                                return _buildFavoritGridCard(_filteredFavorit[index], index);
                              },
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ── APP BAR ───────────────────────────────────────────────────────────────
  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: Color(0xFF0A192F),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 15),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'Favorit Saya',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  // ── SEARCH BAR ────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(12),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: _onSearch,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: const InputDecoration(
            hintText: 'Cari cabang favorit...',
            hintStyle: TextStyle(color: Color(0xFF4A5568), fontSize: 13),
            prefixIcon: Icon(Icons.search, color: Color(0xFF4A5568), size: 20),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 13),
          ),
        ),
      ),
    );
  }

  // ── GRID CARD VERSION (Dengan Semua Komponen Lengkap) ──────────────────────
  Widget _buildFavoritGridCard(Map<String, dynamic> item, int index) {
    final namaCabang = item['nama_cabang']?.toString() ?? 'Nama Cabang Tidak Diketahui';
    final fotoCabang = item['gambar']?.toString();
    final gpsData = item['koordinat_gps']?.toString();
    
    String teksJarak = '0 km';
    if (gpsData != null && gpsData.isNotEmpty) {
      teksJarak = '1 km';
    }

    const List<String> kategori = ['Disukai', 'Universal', 'Merk'];

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 1. Bagian Foto Cabang ──
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                child: (fotoCabang != null && fotoCabang.isNotEmpty)
                    ? Image.network(
                        fotoCabang,
                        height: 95, 
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _placeholder(),
                      )
                    : _placeholder(),
              ),
              // Tombol Love Jingga
              Positioned(
                top: 6,
                right: 6,
                child: GestureDetector(
                  onTap: () => _hapusFavorit(item, index),
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      color: Color(0xFF020C1B),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.favorite, color: Color(0xFFFF8C00), size: 14),
                  ),
                ),
              ),
            ],
          ),

          // ── 2. Bagian Chip Kategori (Bisa Di-scroll Horizontal) ──
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: kategori.map((k) {
                  final isDisukai = k == 'Disukai';
                  return Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: isDisukai 
                          ? const Color(0xFFE91E63).withOpacity(0.15) 
                          : const Color(0xFF1C2333),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDisukai 
                            ? const Color(0xFFE91E63).withOpacity(0.4) 
                            : Colors.white12,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isDisukai) ...[
                          const Icon(Icons.favorite, color: Color(0xFFE91E63), size: 9),
                          const SizedBox(width: 2),
                        ],
                        Text(
                          k, 
                          style: TextStyle(
                            color: isDisukai ? const Color(0xFFE91E63) : Colors.white60, 
                            fontSize: 9,
                          )
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // ── 3. Bagian Informasi Nama & Detail Jarak ──
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    namaCabang,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Color(0xFFFF8C00), size: 12),
                      const SizedBox(width: 2),
                      const Text('4.5', style: TextStyle(color: Colors.white70, fontSize: 10)),
                      const SizedBox(width: 4),
                      const Text('|', style: TextStyle(color: Colors.white24, fontSize: 10)),
                      const SizedBox(width: 4),
                      const Icon(Icons.location_on, color: Colors.grey, size: 11),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          teksJarak,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.grey, fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── EMPTY STATE ───────────────────────────────────────────────────────────
  Widget _buildEmpty() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.5,
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.favorite_border, color: Colors.white12, size: 64),
              SizedBox(height: 16),
              Text('Belum ada cabang favorit', style: TextStyle(color: Colors.white38, fontSize: 15)),
              SizedBox(height: 6),
              Text(
                'Ketuk ikon ❤️ di halaman detail cabang\nuntuk memunculkannya di sini.',
                style: TextStyle(color: Colors.white24, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _placeholder() {
    return Container(
      height: 95,
      width: double.infinity,
      color: const Color(0xFF1C2333),
      child: const Icon(Icons.store, color: Colors.white24, size: 26),
    );
  }
}