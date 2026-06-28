import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:teknisiku/service/detail_toko_service.dart';
import 'package:teknisiku/service/dashboard_service.dart';
import 'package:teknisiku/pages/user/cabang_detail.dart';

class DetailTokoPage extends StatefulWidget {
  final String idToko;
  final String namaToko;
  final String logoUrl;
  final String deskripsi;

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
  final DashboardService _dashboardService = DashboardService();

  Map<String, dynamic>? _tokoDetail;
  List<Map<String, dynamic>> _cabangList = [];
  List<Map<String, dynamic>> _filteredList = [];
  Set<String> _favoritIds = {};
  Map<String, dynamic> _statusMap = {};
  Position? _currentPosition;

  // Brand rating & reviews (computed from API gateway brand-summary)
  double? _brandRating;
  int _brandReviewCount = 0;

  bool _isLoading = true;
  String? _errorMessage;
  String _selectedFilter = 'Terdekat';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  final List<String> _filterOptions = ['Terdekat', 'Populer', 'Terbaik', 'Terbaru'];

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _service.getTokoDetail(widget.idToko),
        _service.getCabangListByToko(widget.idToko),
        _service.getFavoritIds(),
        _dashboardService.getBranchStatusMap(),
        _dashboardService.getBrandSummary(),
      ]);

      if (!mounted) return;

      final tokoRes = results[0] as Map<String, dynamic>?;
      final cabangRes = results[1] as List<Map<String, dynamic>>;
      final favoritRes = results[2] as Set<String>;
      final statusMap = results[3] as Map<String, dynamic>;
      final brandSummary = results[4] as List<Map<String, dynamic>>;
      if (_currentPosition == null) {
        _currentPosition = await _getCurrentPosition();
      }

      if (_currentPosition != null) {
        for (var branch in cabangRes) {
          final gpsCoords = branch['koordinat_gps']?.toString();
          if (gpsCoords != null && gpsCoords.contains(',')) {
            try {
              final parts = gpsCoords.split(',');
              final lat = double.parse(parts[0].trim());
              final lng = double.parse(parts[1].trim());
              final distance = Geolocator.distanceBetween(
                _currentPosition!.latitude,
                _currentPosition!.longitude,
                lat,
                lng,
              );
              branch['distance'] = distance / 1000;
            } catch (e) {
              branch['distance'] = double.infinity;
            }
          } else {
            branch['distance'] = double.infinity;
          }
        }
      }

      if (!mounted) return;

      setState(() {
        _tokoDetail = tokoRes;
        _cabangList = cabangRes;
        _filteredList = List.from(cabangRes);
        _favoritIds = favoritRes;
        _statusMap = statusMap;

        // Compute brand rating & review count from brand summary (filter by id_toko)
        try {
          final targetId = widget.idToko.trim();
          final match = brandSummary.firstWhere(
              (b) => (b['id_toko'] ?? '').toString().trim() == targetId,
              orElse: () => {});
          if (match.isNotEmpty) {
            _brandRating = double.tryParse((match['rating'] ?? '0').toString()) ?? 0.0;
            _brandReviewCount = int.tryParse((match['review_count'] ?? '0').toString()) ?? 0;
          } else {
            _brandRating = null;
            _brandReviewCount = 0;
          }
        } catch (e) {
          _brandRating = null;
          _brandReviewCount = 0;
        }

        if (_cabangList.isEmpty) {
          _errorMessage = "Toko ini belum mendaftarkan cabang aktif.";
        }

        _applyFilter(_selectedFilter);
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

  Future<Position?> _getCurrentPosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }

    if (permission == LocationPermission.deniedForever) return null;

    return await Geolocator.getCurrentPosition();
  }

  void _applyFilter(String filter) {
    setState(() {
      _selectedFilter = filter;
      List<Map<String, dynamic>> temp = List.from(_cabangList);

      switch (filter) {
        case 'Terbaik':
          temp.sort((a, b) =>
              ((b['rating'] ?? 0) as num).compareTo((a['rating'] ?? 0) as num));
          break;
        case 'Populer':
          temp.sort((a, b) =>
              ((b['ulasan_count'] ?? 0) as num)
                  .compareTo((a['ulasan_count'] ?? 0) as num));
          break;
        case 'Terbaru':
          temp.sort((a, b) {
            final t1 = DateTime.tryParse(a['created_at']?.toString() ?? '') ?? DateTime(2000);
            final t2 = DateTime.tryParse(b['created_at']?.toString() ?? '') ?? DateTime(2000);
            return t2.compareTo(t1);
          });
          break;
        case 'Terdekat':
          temp.sort((a, b) {
            double distA = (a['distance'] ?? double.infinity) as double;
            double distB = (b['distance'] ?? double.infinity) as double;
            return distA.compareTo(distB);
          });
          break;
      }

      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        temp = temp.where((t) {
          final nama = (t['nama_cabang'] ?? '').toString().toLowerCase();
          final alamat =
              (t['alamat_lengkap'] ?? '').toString().toLowerCase();
          return nama.contains(q) || alamat.contains(q);
        }).toList();
      }

      _filteredList = temp;
    });
  }

  void _onSearch(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() => _searchQuery = value);
        _applyFilter(_selectedFilter);
      }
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
                      child: CircularProgressIndicator(color: Color(0xFF1E6AFB)))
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
                fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildProfilTokoHeader() {
    final String namaToko =
        _tokoDetail?['nama_toko']?.toString() ?? widget.namaToko;
    final String logoUrl =
        (_tokoDetail?['logo_toko'] ??
                _tokoDetail?['logo_url'] ??
                widget.logoUrl)
            .toString();
    final String deskripsi =
        (_tokoDetail?['deskripsi'] ?? widget.deskripsi).toString();

    final int totalCabangTersedia = _cabangList.length;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            clipBehavior: Clip.antiAlias,
            child: (logoUrl.isNotEmpty &&
                    (logoUrl.startsWith('http') || logoUrl.contains('supabase')))
                ? Image.network(
                    logoUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => _defaultLogo(),
                  )
                : _defaultLogo(),
          ),
          const SizedBox(height: 16),
          Text(
            namaToko,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.star_rounded, color: Color(0xFFFF8C00), size: 18),
              const SizedBox(width: 4),
              Text(
                _brandRating != null
                    ? '${_brandRating!.toStringAsFixed(1)} ($_brandReviewCount Review${_brandReviewCount == 1 ? '' : 's'})'
                    : ' - (0 Review)',
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w500),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text('|',
                    style: TextStyle(color: Colors.white30, fontSize: 13)),
              ),
              const Icon(Icons.storefront_rounded, color: Color(0xFF1E6AFB), size: 16),
              const SizedBox(width: 6),
              Text(
                '$totalCabangTersedia Cabang Tersedia',
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            deskripsi.isNotEmpty
                ? deskripsi
                : "Layanan penyedia jasa service profesional terpercaya.",
            style:
                const TextStyle(color: Color(0xFF8B9BB4), fontSize: 13, height: 1.5),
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
              child: Text(_errorMessage!,
                  style: const TextStyle(color: Colors.amber, fontSize: 12)),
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
            hintText: "Cari cabang brand atau lokasi service...",
            hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
            prefixIcon:
                const Icon(Icons.search, color: Colors.grey, size: 20),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon:
                        const Icon(Icons.clear, color: Colors.grey, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                      _applyFilter(_selectedFilter);
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
          onChanged: _onSearch,
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _filterOptions.length,
        itemBuilder: (context, index) {
          final filter = _filterOptions[index];
          final isSelected = _selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: InkWell(
              onTap: () => _applyFilter(filter),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF1E6AFB)
                      : const Color(0xFF0A192F),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: isSelected ? Colors.transparent : Colors.white12),
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.grey,
                    fontSize: 12,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLabelDaftarCabang() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text('Pilih Cabang Terdekat',
          style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildCabangGrid() {
    if (_filteredList.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: Text('Cabang tidak ditemukan',
              style: TextStyle(color: Colors.white38, fontSize: 14)),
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
          childAspectRatio: 0.65,
        ),
        itemBuilder: (context, index) {
          final cabang = _filteredList[index];
          final idCabang = cabang['id_cabang']?.toString() ?? '';
          final isFav = _favoritIds.contains(idCabang);
          final status = _statusMap[idCabang];
          final isOpen = status?['is_open'] == true;

          bool isNew = false;
          final createdStr = cabang['created_at']?.toString();
          if (createdStr != null && createdStr.isNotEmpty) {
            final createdDate = DateTime.tryParse(createdStr);
            if (createdDate != null) {
              isNew = DateTime.now().difference(createdDate).inDays <= 7;
            }
          }

          return _CabangCard(
            cabang: cabang,
            isFavorit: isFav,
            isOpen: isOpen,
            isNew: isNew,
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
  final bool isOpen;
  final bool isNew;
  final VoidCallback onFavoritTap;

  const _CabangCard({
    required this.cabang,
    required this.isFavorit,
    required this.isOpen,
    required this.isNew,
    required this.onFavoritTap,
  });

  @override
  Widget build(BuildContext context) {
    final nama = cabang['nama_cabang'] ?? 'Cabang Utama';
    final imageUrl = (cabang['gambar'] ?? '').toString();
    final alamat = cabang['alamat_lengkap'] ?? 'Lokasi tidak ditentukan';
    final deskripsi = cabang['deskripsi_toko']?.toString() ?? '';
    final rating = cabang['rating'];
    final ratingDisplay =
        rating != null && rating != '0' && rating != '0.0'
            ? rating.toString()
            : '-';
    final distance = (cabang['distance'] as double?) ?? double.infinity;
    final distanceText = distance != double.infinity
        ? "${distance.toStringAsFixed(1)} km"
        : "- km";

    return GestureDetector(
      onTap: () {
        final idCabang =
            (cabang['id_cabang'] ?? cabang['id'] ?? '').toString();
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
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: isOpen ? Colors.white10 : Colors.red.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: double.infinity,
                        height: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white10,
                          image: imageUrl.isNotEmpty
                              ? DecorationImage(
                                  image: NetworkImage(imageUrl),
                                  fit: BoxFit.cover)
                              : null,
                        ),
                        child: imageUrl.isEmpty
                            ? const Icon(Icons.image_outlined,
                                color: Colors.grey)
                            : null,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: GestureDetector(
                        onTap: onFavoritTap,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: const Color(0xFF020C1B).withOpacity(0.9),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isFavorit
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: isFavorit ? Colors.red : Colors.white70,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isOpen
                              ? Colors.green.withOpacity(0.9)
                              : Colors.red.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isOpen
                                  ? Icons.check_circle_rounded
                                  : Icons.block_rounded,
                              size: 10,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              isOpen ? "Buka" : "Tutup",
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(
                  left: 10, right: 10, bottom: 12, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isNew)
                    Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xFF1E6AFB), borderRadius: BorderRadius.circular(4)),
                      child: const Text("Baru", style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                    ),
                  Text(nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.location_on,
                          color: Colors.grey, size: 12),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          alamat,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  SizedBox(
                    height: 36,
                    child: Text(
                      deskripsi.isNotEmpty ? deskripsi : '',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white60, fontSize: 9),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          color: Color(0xFFFF8C00), size: 15),
                      Text(" $ratingDisplay",
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 11)),
                      const Spacer(),
                      const Icon(Icons.location_on,
                          color: Colors.grey, size: 12),
                      const SizedBox(width: 2),
                      Text(distanceText,
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 11)),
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
}
