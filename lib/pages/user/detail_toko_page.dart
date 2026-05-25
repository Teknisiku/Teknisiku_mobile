import 'package:flutter/material.dart';
import '../../../service/detail_toko_service.dart';

class DetailTokoPage extends StatefulWidget {
  final String cabangId;
  final String cabangNama;

  const DetailTokoPage({
    super.key,
    required this.cabangId,
    required this.cabangNama,
  });

  @override
  State<DetailTokoPage> createState() => _DetailTokoPageState();
}

class _DetailTokoPageState extends State<DetailTokoPage> {
  final DetailTokoService _service = DetailTokoService();

  Map<String, dynamic>? _cabangDetail;
  bool _isLoading = true;
  String _selectedFilter = 'Terdekat';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _filterOptions = ['Terdekat', 'Populer', 'Terbaik', 'Termurah'];

  final List<Map<String, dynamic>> _dummyTokoList = [
    {
      'nama': 'Golden Service',
      'kategori': 'Hardware & Upgrade',
      'rating': 4.8,
      'ulasan': 120,
      'is_favorit': true,
      'foto_url': 'https://images.unsplash.com/photo-1597872200969-2b65d56bd16b?w=400',
    },
    {
      'nama': 'Beitoolin Banyumanik',
      'kategori': 'Software & OS',
      'rating': 4.5,
      'ulasan': 98,
      'is_favorit': true,
      'foto_url': 'https://images.unsplash.com/photo-1518770660439-4636190af475?w=400',
    },
    {
      'nama': 'TechFix Semarang',
      'kategori': 'Screen Replacement',
      'rating': 4.3,
      'ulasan': 74,
      'is_favorit': false,
      'foto_url': 'https://images.unsplash.com/photo-1581091226825-a6a2a5aee158?w=400',
    },
    {
      'nama': 'iRepair Center',
      'kategori': 'Apple Specialist',
      'rating': 4.9,
      'ulasan': 210,
      'is_favorit': false,
      'foto_url': 'https://images.unsplash.com/photo-1491933382434-500287f9b54b?w=400',
    },
    {
      'nama': 'Gadget Studio',
      'kategori': 'Universal Repair',
      'rating': 4.2,
      'ulasan': 55,
      'is_favorit': false,
      'foto_url': 'https://images.unsplash.com/photo-1555774698-0b77e0d5fac6?w=400',
    },
    {
      'nama': 'ProTech Service',
      'kategori': 'Hardware & Upgrade',
      'rating': 4.6,
      'ulasan': 88,
      'is_favorit': false,
      'foto_url': 'https://images.unsplash.com/photo-1563770660941-20978e870e26?w=400',
    },
  ];

  List<Map<String, dynamic>> _filteredList = [];

  @override
  void initState() {
    super.initState();
    _filteredList = List.from(_dummyTokoList);
    _loadCabangDetail();
  }

  Future<void> _loadCabangDetail() async {
    setState(() => _isLoading = true);
    final detail = await _service.getCabangDetail(widget.cabangId);
    setState(() {
      _cabangDetail = detail;
      _isLoading = false;
    });
  }

  void _applyFilter(String filter) {
    setState(() {
      _selectedFilter = filter;
      List<Map<String, dynamic>> temp = List.from(_dummyTokoList);

      switch (filter) {
        case 'Terbaik':
          temp.sort((a, b) => (b['rating'] as double).compareTo(a['rating'] as double));
          break;
        case 'Populer':
          temp.sort((a, b) => (b['ulasan'] as int).compareTo(a['ulasan'] as int));
          break;
        case 'Termurah':
          temp = temp.reversed.toList();
          break;
        default:
          break;
      }

      if (_searchQuery.isNotEmpty) {
        temp = temp
            .where((t) => (t['nama'] as String)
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
                  ? const Center(
                      child: CircularProgressIndicator(color: Color(0xFF1E6AFB)),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadCabangDetail,
                      color: const Color(0xFF1E6AFB),
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildCabangInfo(),
                            _buildSearchBar(),
                            const SizedBox(height: 14),
                            _buildFilterChips(),
                            const SizedBox(height: 20),
                            _buildUntukAndaLabel(),
                            const SizedBox(height: 12),
                            _buildTokoGrid(),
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

  // ─── APP BAR ─────────────────────────────────────────────────────────────────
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
              child: const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 15),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'Detail Toko',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ─── INFO CABANG ─────────────────────────────────────────────────────────────
  Widget _buildCabangInfo() {
    final rating = _cabangDetail?['rating']?.toString() ?? '4.5';
    final ulasan = _cabangDetail?['ulasan_count']?.toString() ?? '153';
    final stok = _cabangDetail?['stok_tersedia']?.toString() ?? '15';
    final logoUrl = _cabangDetail?['logo_url'];
    final deskripsi = _cabangDetail?['deskripsi'] ??
        'Norem ipsum dolor sit amet, consectetur adipiscing elit. Nunc vulputate libero et velit interdum, ac aliquet odio mattis.';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Logo ──
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFF1E6AFB),
              borderRadius: BorderRadius.circular(14),
            ),
            clipBehavior: Clip.antiAlias,
            child: logoUrl != null && logoUrl.toString().isNotEmpty
                ? Image.network(
                    logoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _defaultLogo(),
                  )
                : _defaultLogo(),
          ),

          const SizedBox(height: 14),

          // ── NAMA DINAMIS dari widget.cabangNama ──
          Text(
            widget.cabangNama,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          // ── Rating & Toko ──
          Row(
            children: [
              const Icon(Icons.star_rounded, color: Color(0xFFFF8C00), size: 17),
              const SizedBox(width: 4),
              Text(
                '$rating ($ulasan Review)',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(width: 16),
              const Icon(Icons.store_outlined, color: Color(0xFF1E6AFB), size: 17),
              const SizedBox(width: 4),
              Text(
                '$stok Toko Tersedia',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Deskripsi ──
          Text(
            deskripsi,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF8B9BB4),
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _defaultLogo() {
    return const Center(
      child: Text(
        'hp',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 22,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }

  // ─── SEARCH BAR ──────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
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
            hintText: 'Cari toko disini atau toko disini',
            hintStyle: TextStyle(color: Color(0xFF4A5568), fontSize: 13),
            prefixIcon: Icon(Icons.search, color: Color(0xFF4A5568), size: 20),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 13),
          ),
        ),
      ),
    );
  }

  // ─── FILTER CHIPS ─────────────────────────────────────────────────────────────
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
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF1E6AFB)
                            : const Color(0xFF0A192F),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected ? Colors.transparent : Colors.white12,
                        ),
                      ),
                      child: Text(
                        filter,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.white60,
                          fontSize: 13,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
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

  // ─── UNTUK ANDA LABEL ────────────────────────────────────────────────────────
  Widget _buildUntukAndaLabel() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        'Untuk Anda',
        style: TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ─── TOKO GRID ────────────────────────────────────────────────────────────────
  Widget _buildTokoGrid() {
    if (_filteredList.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: Text(
            'Tidak ada toko ditemukan',
            style: TextStyle(color: Colors.white38, fontSize: 14),
          ),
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
          final toko = _filteredList[index];
          return _TokoCard(toko: toko);
        },
      ),
    );
  }
}

// ─── TOKO CARD ────────────────────────────────────────────────────────────────
class _TokoCard extends StatefulWidget {
  final Map<String, dynamic> toko;
  const _TokoCard({required this.toko});

  @override
  State<_TokoCard> createState() => _TokoCardState();
}

class _TokoCardState extends State<_TokoCard> {
  late bool _isFav;

  @override
  void initState() {
    super.initState();
    _isFav = widget.toko['is_favorit'] == true;
  }

  @override
  Widget build(BuildContext context) {
    final nama = widget.toko['nama'] ?? 'Toko';
    final kategori = widget.toko['kategori'] ?? '';
    final rating = widget.toko['rating']?.toString() ?? '0';
    final imageUrl = widget.toko['foto_url']?.toString() ?? '';

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(14)),
                child: imageUrl.isNotEmpty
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
                  onTap: () => setState(() => _isFav = !_isFav),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: Color(0xFF020C1B),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isFav ? Icons.favorite : Icons.favorite_border,
                      color: _isFav ? Colors.red : Colors.white70,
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
                Text(
                  nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  kategori,
                  style: const TextStyle(color: Colors.grey, fontSize: 10),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        color: Color(0xFFFF8C00), size: 13),
                    const SizedBox(width: 3),
                    Text(
                      rating,
                      style: const TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                    const Spacer(),
                    const Icon(Icons.location_on, color: Colors.grey, size: 12),
                    const Text(
                      '1 km',
                      style: TextStyle(color: Colors.grey, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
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