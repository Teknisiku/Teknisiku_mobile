import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:teknisiku/service/dashboard_service.dart';
import 'package:teknisiku/service/favorit_service.dart';
import 'package:teknisiku/pages/user/cabang_detail.dart';

class DaftarCabangPage extends StatefulWidget {
  const DaftarCabangPage({super.key});

  @override
  State<DaftarCabangPage> createState() => _DaftarCabangPageState();
}

class _DaftarCabangPageState extends State<DaftarCabangPage> {
  final DashboardService _dashboardService = DashboardService();
  final FavoritService _favoritService = FavoritService();
  String _selectedFilter = "Terdekat";
  bool _isLoadingBranches = true;
  List<Map<String, dynamic>> _branchesList = [];
  Position? _currentPosition;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  Timer? _debounceTimer;
  final Set<String> _favoritIds = <String>{};

  @override
  void initState() {
    super.initState();
    _initData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _initData() {
    _loadBranches();
    _loadFavoritIds();
  }

  void _loadBranches() {
    setState(() => _isLoadingBranches = true);
    _fetchAndProcessBranches().then((data) {
      if (mounted) {
        setState(() {
          _branchesList = data;
          _isLoadingBranches = false;
        });
      }
    });
  }

  Future<void> _loadFavoritIds() async {
    try {
      final list = await _favoritService.getFavoritSaya();
      if (mounted) {
        final ids = list
            .where((f) => f['id_cabang'] != null)
            .map((f) => f['id_cabang'].toString())
            .toSet();
        setState(() {
          _favoritIds
            ..clear()
            ..addAll(ids);
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleFavorit(String idCabang) async {
    final isFav = _favoritIds.contains(idCabang);
    bool success;
    if (isFav) {
      success = await _favoritService.hapusFavorit(idCabang);
    } else {
      success = await _favoritService.tambahFavorit(idCabang);
    }
    if (mounted && success) {
      setState(() {
        if (isFav) {
          _favoritIds.remove(idCabang);
        } else {
          _favoritIds.add(idCabang);
        }
      });
    }
  }

  Future<List<Map<String, dynamic>>> _fetchAndProcessBranches() async {
    List<Map<String, dynamic>> branches = await _dashboardService.getNearbyBranches(filter: _selectedFilter);

    final statusMap = await _dashboardService.getBranchStatusMap();
    for (var branch in branches) {
      final idCabang = branch['id_cabang']?.toString() ?? '';
      final status = statusMap[idCabang];
      branch['is_open'] = status?['is_open'] ?? false;
      branch['is_libur'] = status?['is_libur'] ?? false;
    }

    if (_currentPosition == null) {
      _currentPosition = await _getCurrentPosition();
    }

    if (_currentPosition != null) {
      for (var branch in branches) {
        final String? gpsCoords = branch['koordinat_gps'];
        if (gpsCoords != null && gpsCoords.contains(',')) {
          try {
            final parts = gpsCoords.split(',');
            double lat = double.parse(parts[0].trim());
            double lng = double.parse(parts[1].trim());
            double distance = Geolocator.distanceBetween(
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

      if (_selectedFilter == "Terdekat") {
        branches.sort((a, b) {
          double distA = a['distance'] ?? double.infinity;
          double distB = b['distance'] ?? double.infinity;
          return distA.compareTo(distB);
        });
      }
    }

    return branches;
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

  void _refreshData() {
    setState(() {
      _initData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            child: RefreshIndicator(
              onRefresh: () async => _refreshData(),
              color: const Color(0xFF1E6AFB),
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        _buildHeader(),
                        const SizedBox(height: 8),
                        _buildSearchBar(),
                        const SizedBox(height: 12),
                        _buildFilterSection(),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                  _buildSliverVerticalShopGrid(),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 40),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        "Daftar Cabang Lengkap",
        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
      ),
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
            prefixIcon: const Icon(Icons.search, color: Colors.grey, size: 20),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, color: Colors.grey, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
          onChanged: (value) {
            _debounceTimer?.cancel();
            _debounceTimer = Timer(const Duration(milliseconds: 300), () {
              setState(() => _searchQuery = value);
            });
          },
        ),
      ),
    );
  }

  Widget _buildFilterSection() {
    List<String> filters = ["Terdekat", "Populer", "Terbaik", "Terbaru"];
    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: filters.length,
        itemBuilder: (context, index) {
          bool isSelected = _selectedFilter == filters[index];
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedFilter = filters[index];
                });
                _loadBranches();
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF1E6AFB) : const Color(0xFF0A192F),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isSelected ? Colors.transparent : Colors.white12),
                ),
                child: Text(
                  filters[index],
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

  Widget _buildSliverVerticalShopGrid() {
    if (_isLoadingBranches) {
      return const SliverToBoxAdapter(
        child: Center(child: CircularProgressIndicator(color: Color(0xFF1E6AFB))),
      );
    }

    final filteredBranches = _searchQuery.isEmpty
        ? _branchesList
        : _branchesList.where((b) {
            final nama = (b['nama_cabang'] ?? '').toString().toLowerCase();
            final alamat = (b['alamat_lengkap'] ?? '').toString().toLowerCase();
            final q = _searchQuery.toLowerCase();
            return nama.contains(q) || alamat.contains(q);
          }).toList();

    if (filteredBranches.isEmpty) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Center(child: Text("Tidak ada toko ditemukan", style: TextStyle(color: Colors.white60, fontSize: 13))),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 0.65,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final item = filteredBranches[index];
                final idCabang = (item['id_cabang'] ?? item['id'] ?? '').toString();
                final isOpen = item['is_open'] == true;
                final ratingVal = item['rating'];
                final ratingStr = ratingVal != null ? ratingVal.toString() : null;

                bool isNew = false;
                final createdAtStr = item['created_at'];
                if (createdAtStr != null) {
                  try {
                    final createdAt = DateTime.parse(createdAtStr.toString());
                    if (DateTime.now().difference(createdAt).inDays < 7) {
                      isNew = true;
                    }
                  } catch (_) {}
                }

                return _buildShopCard(
                  idCabang: idCabang,
                  name: item['nama_cabang'] ?? "Jakarta Service Center",
                  rating: ratingStr,
                  imageUrl: item['gambar'],
                  address: item['alamat_lengkap'] ?? "-",
                  deskripsi: item['deskripsi_toko']?.toString() ?? '',
                  distance: item['distance'],
                  isOpen: isOpen,
                  isNew: isNew,
                  isFavorit: _favoritIds.contains(idCabang),
                  onFavoritTap: () => _toggleFavorit(idCabang),
                );
              },
              childCount: filteredBranches.length,
            ),
          ),
        );
  }

  Widget _buildShopCard({
    required String idCabang,
    required String name,
    String? rating,
    String? imageUrl,
    required String address,
    String deskripsi = '',
    double? distance,
    bool isOpen = false,
    bool isNew = false,
    bool isFavorit = false,
    VoidCallback? onFavoritTap,
  }) {
    String distanceText = distance != null && distance != double.infinity
        ? "${distance.toStringAsFixed(1)} km"
        : "- km";
    String ratingDisplay = rating != null && rating != '0' && rating != '0.0' ? rating : '-';

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CabangDetailPage(idCabang: idCabang),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isOpen ? Colors.white10 : Colors.red.withOpacity(0.2)),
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
                          image: imageUrl != null && imageUrl.isNotEmpty ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover) : null,
                        ),
                        child: imageUrl == null || imageUrl.isEmpty ? const Icon(Icons.image_outlined, color: Colors.grey) : null,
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
                            isFavorit ? Icons.favorite : Icons.favorite_border,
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
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isOpen ? Colors.green.withOpacity(0.9) : Colors.red.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isOpen ? Icons.check_circle_rounded : Icons.block_rounded,
                              size: 10,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              isOpen ? "Buka" : "Tutup",
                              style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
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
              padding: const EdgeInsets.only(left: 10, right: 10, bottom: 12, top: 4),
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
                  Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.location_on, color: Colors.grey, size: 12),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(address, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.grey, fontSize: 10)),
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
                      style: const TextStyle(color: Colors.white60, fontSize: 9),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Color(0xFFFF8C00), size: 15),
                      Text(" $ratingDisplay", style: const TextStyle(color: Colors.white70, fontSize: 11)),
                      const Spacer(),
                      const Icon(Icons.location_on, color: Colors.grey, size: 12),
                      const SizedBox(width: 2),
                      Text(distanceText, style: const TextStyle(color: Colors.grey, fontSize: 11)),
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

  Widget _buildSectionTitle(String title, {VoidCallback? onSeeAllTap}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        GestureDetector(
          onTap: onSeeAllTap,
          child: Text(
            "Lihat Semua",
            style: TextStyle(
              color: onSeeAllTap != null ? const Color(0xFF1E6AFB) : Colors.grey.withOpacity(0.5),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
