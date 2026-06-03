import 'package:flutter/material.dart';
import '../../../service/detail_toko_service.dart';
import 'package:teknisiku/pages/user/cabang_detail.dart';


class DetailTokoPage extends StatefulWidget {
  final String idToko;       // ID Toko Utama
  final String namaToko;     // Nama Toko dari Dashboard
  final String logoUrl;      // Fallback logo awal
  final String deskripsi;    // Fallback deskripsi awal

  const DetailTokoPage({
    super.key,
    required this.idToko,
    required this.namaToko,
    required this.logoUrl,
    required this.deskripsi,
  });

  @override
  State<DetailTokoPage> createState() => _DetailTokoPageState();
}

class _DetailTokoPageState extends State<DetailTokoPage> {
  final DetailTokoService _service = DetailTokoService();

  Map<String, dynamic>? _tokoDetail; // Data dari tabel 'toko'
  List<Map<String, dynamic>> _cabangList = []; // Daftar dari tabel 'cabang'
  List<Map<String, dynamic>> _filteredList = [];
  Set<String> _favoritIds = {};

  bool _isLoading = true;
  String? _errorMessage; 
  String _selectedFilter = 'Terdekat';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _filterOptions = ['Terdekat', 'Populer', 'Terbaik', 'Termurah'];

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Ambil detail profil Toko dan daftar Cabang secara paralel
      final results = await Future.wait([
        _service.getTokoDetail(widget.idToko),
        _service.getCabangListByToko(widget.idToko),
        _service.getFavoritIds(),
      ]);

      if (!mounted) return;

      final tokoRes = results[0] as Map<String, dynamic>?;
      final cabangRes = results[1] as List<Map<String, dynamic>>;
      final favoritRes = results[2] as Set<String>;

      setState(() {
        _tokoDetail = tokoRes;
        _cabangList = cabangRes;
        _filteredList = List.from(cabangRes);
        _favoritIds = favoritRes;

        if (_cabangList.isEmpty) {
          _errorMessage = "Toko ini belum mendaftarkan cabang aktif.";
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = "Gagal memuat data dari server.";
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _applyFilter(String filter) {
    setState(() {
      _selectedFilter = filter;
      List<Map<String, dynamic>> temp = List.from(_cabangList);

      switch (filter) {
        case 'Terbaik':
          temp.sort((a, b) => ((b['rating'] ?? 0) as num).compareTo((a['rating'] ?? 0) as num));
          break;
        case 'Populer':
          temp.sort((a, b) => ((b['ulasan_count'] ?? 0) as num).compareTo((a['ulasan_count'] ?? 0) as num));
          break;
        case 'Termurah':
          temp.sort((a, b) => ((a['harga_mulai'] ?? 0) as num).compareTo((b['harga_mulai'] ?? 0) as num));
          break;
        default:
          break;
      }

      if (_searchQuery.isNotEmpty) {
        temp = temp
            .where((t) => (t['nama_cabang'] ?? '')
                .toString()
                .toLowerCase()
                .contains(_searchQuery.toLowerCase()))
            .toList();
      }

      _filteredList = temp;
    });
  }

  void _onSearch(String value) {
    setState(() {
      _searchQuery = value;
      _applyFilter(_selectedFilter);
    });
  }

  Future<void> _onToggleFavorit(String idCabang) async {
    final jadiFavorit = await _service.toggleFavorit(idCabang);
    setState(() {
      if (jadiFavorit) {
        _favoritIds.add(idCabang);
      } else {
        _favoritIds.remove(idCabang);
      }
    });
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
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF1E6AFB)))
                  : RefreshIndicator(
                      onRefresh: _loadAllData,
                      color: const Color(0xFF1E6AFB),
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildProfilTokoHeader(), 
                            if (_errorMessage != null) _buildWarningBanner(),
                            _buildSearchBar(),
                            const SizedBox(height: 14),
                            _buildFilterChips(),
                            const SizedBox(height: 20),
                            _buildLabelDaftarCabang(),
                            const SizedBox(height: 12),
                            _buildCabangGrid(),
                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// REVISI 1: Judul AppBar diganti menjadi "Detail Toko" sesuai mockup mockup_3d583c.jpg
  Widget _buildAppBar() {
    return Container(
      color: const Color(0xFF020C1B),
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
            'Detail Toko',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  /// HEADER PROFIL TOKO (LOGO, NAMA, METADATA RATING & DESKRIPSI)
  Widget _buildProfilTokoHeader() {
    final String namaToko = _tokoDetail?['nama_toko']?.toString() ?? widget.namaToko;
    final String logoUrl = (_tokoDetail?['logo_toko'] ?? _tokoDetail?['logo_url'] ?? widget.logoUrl).toString();
    final String deskripsi = (_tokoDetail?['deskripsi'] ?? widget.deskripsi).toString();
    
    final int totalCabangTersedia = _cabangList.length;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, 
        children: [
          // TAMPILAN LOGO TOKO (MUTLAK DARI TABEL TOKO)
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            clipBehavior: Clip.antiAlias,
            child: (logoUrl.isNotEmpty && (logoUrl.startsWith('http') || logoUrl.contains('supabase')))
                ? Image.network(
                    logoUrl, 
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => _defaultLogo(),
                  )
                : _defaultLogo(),
          ),
          const SizedBox(height: 16),
          
          // NAMA TOKO
          Text(
            namaToko,
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          
          /// REVISI 2: Menambahkan Metadata Rating, Review, dan total Cabang yang sejajar sesuai Mockup
          Row(
            children: [
              const Icon(Icons.star_rounded, color: Color(0xFFFF8C00), size: 18),
              const SizedBox(width: 4),
              const Text(
                '4.5 (153 Review)',
                style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text('|', style: TextStyle(color: Colors.white30, fontSize: 13)),
              ),
              const Icon(Icons.storefront_rounded, color: Color(0xFF1E6AFB), size: 16),
              const SizedBox(width: 6),
              Text(
                '$totalCabangTersedia Cabang Tersedia',
                style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 14),
          
          // DESKRIPSI TOKO
          Text(
            deskripsi.isNotEmpty ? deskripsi : "Layanan penyedia jasa service profesional terpercaya.",
            style: const TextStyle(color: Color(0xFF8B9BB4), fontSize: 13, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildWarningBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.amber.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.amber.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.amber, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(_errorMessage!, style: const TextStyle(color: Colors.amber, fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _defaultLogo() {
    return const Center(
      child: Icon(Icons.storefront_rounded, color: Color(0xFF1E6AFB), size: 32),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: _onSearch,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: const InputDecoration(
            hintText: 'Cari lokasi cabang terdekat...',
            hintStyle: TextStyle(color: Color(0xFF4A5568), fontSize: 13),
            prefixIcon: Icon(Icons.search, color: Color(0xFF4A5568), size: 20),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 13),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          const Icon(Icons.tune, color: Colors.white70, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filterOptions.map((filter) {
                  final isSelected = _selectedFilter == filter;
                  return GestureDetector(
                    onTap: () => _applyFilter(filter),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF1E6AFB) : const Color(0xFF0A192F),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: isSelected ? Colors.transparent : Colors.white12),
                      ),
                      child: Text(filter,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.white60,
                            fontSize: 13,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                          )),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWidgetLabel(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildLabelDaftarCabang() => _buildWidgetLabel('Pilih Cabang Terdekat');

  Widget _buildCabangGrid() {
    if (_filteredList.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: Text('Cabang tidak ditemukan', style: TextStyle(color: Colors.white38, fontSize: 14)),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _filteredList.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.82,
        ),
        itemBuilder: (context, index) {
          final cabang = _filteredList[index];
          final idCabang = cabang['id_cabang']?.toString() ?? '';
          final isFav = _favoritIds.contains(idCabang);

          return _CabangCard(
            cabang: cabang,
            isFavorit: isFav,
            onFavoritTap: () => _onToggleFavorit(idCabang),
          );
        },
      ),
    );
  }
}

class _CabangCard extends StatelessWidget {
  final Map<String, dynamic> cabang;
  final bool isFavorit;
  final VoidCallback onFavoritTap;

  const _CabangCard({
    required this.cabang,
    required this.isFavorit,
    required this.onFavoritTap,
  });

  @override
  Widget build(BuildContext context) {
    final nama = cabang['nama_cabang'] ?? 'Cabang Utama';
    final imageUrl = (cabang['gambar'] ?? '').toString();
    final alamat = cabang['alamat_lengkap'] ?? 'Lokasi tidak ditentukan';
    final cardRating = (cabang['rating'] ?? '4.5').toString();
    final cardJarak = (cabang['jarak'] ?? '1.2 km').toString();

    return GestureDetector(
      onTap: () {
        final idCabang = (cabang['id_cabang'] ?? cabang['id'] ?? '').toString();
        if (idCabang.isNotEmpty) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CabangDetailPage(idCabang: idCabang),
            ),
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                  child: (imageUrl.isNotEmpty && imageUrl.startsWith('http'))
                      ? Image.network(
                          imageUrl,
                          height: 110,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _placeholder(),
                        )
                      : _placeholder(),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: onFavoritTap,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: Color(0xFF020C1B),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isFavorit ? Icons.favorite : Icons.favorite_border,
                        color: isFavorit ? Colors.red : Colors.white70,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(
                    alamat,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.grey, fontSize: 10),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Color(0xFFFF8C00), size: 13),
                      const SizedBox(width: 3),
                      Text(cardRating, style: const TextStyle(color: Colors.white60, fontSize: 11)),
                      const Spacer(),
                      const Icon(Icons.location_on, color: Colors.grey, size: 12),
                      Text(' $cardJarak', style: const TextStyle(color: Colors.grey, fontSize: 11)),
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
      height: 110,
      width: double.infinity,
      color: const Color(0xFF1C2333),
      child: const Icon(Icons.store, color: Colors.white24, size: 36),
    );
  }
}