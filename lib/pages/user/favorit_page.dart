import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:teknisiku/service/dashboard_service.dart';
import 'package:teknisiku/service/favorit_service.dart';
import 'package:teknisiku/pages/user/cabang_detail.dart';

class FavoritPage extends StatefulWidget {
  const FavoritPage({super.key});

  @override
  State<FavoritPage> createState() => _FavoritPageState();
}

class _FavoritPageState extends State<FavoritPage> {
  final FavoritService _service = FavoritService();
  final DashboardService _dashboardService = DashboardService();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _allFavorit = [];
  List<Map<String, dynamic>> _filteredFavorit = [];
  bool _isLoading = true;
  Position? _currentPosition;

  @override
  void initState() {
    super.initState();
    _loadFavorit();
  }

  Future<void> _loadFavorit() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final data = await _service.getFavoritSaya();

    // Ambil status buka/tutup untuk semua cabang
    try {
      final statusMap = await _dashboardService.getBranchStatusMap();
      for (var branch in data) {
        final idCabang = branch['id_cabang']?.toString() ?? '';
        final status = statusMap[idCabang];
        branch['is_open'] = status?['is_open'] ?? false;
        branch['is_libur'] = status?['is_libur'] ?? false;
      }
    } catch (_) {}

    // Ambil posisi untuk jarak
    if (_currentPosition == null) {
      _currentPosition = await _getCurrentPosition();
    }

    if (_currentPosition != null) {
      for (var branch in data) {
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
            branch['distance'] = distance / 1000; // simpan dalam km
          } catch (e) {
            branch['distance'] = double.infinity;
          }
        } else {
          branch['distance'] = double.infinity;
        }
      }
    }

    if (mounted) {
      setState(() {
        _allFavorit = data;
        _filteredFavorit = data;
        _isLoading = false;
      });
    }
  }

  Future<Position?> _getCurrentPosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return null;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return null;
    }

    return await Geolocator.getCurrentPosition();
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
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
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
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                                childAspectRatio: 0.65,
                              ),
                              itemCount: _filteredFavorit.length,
                              itemBuilder: (context, index) {
                                final item = _filteredFavorit[index];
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
                                  name: item['nama_cabang'] ?? "Cabang Tidak Diketahui",
                                  rating: ratingStr,
                                  imageUrl: item['gambar'],
                                  address: item['alamat_lengkap'] ?? "-",
                                  deskripsi: item['deskripsi_toko']?.toString() ?? '',
                                  distance: item['distance'],
                                  isOpen: isOpen,
                                  isNew: isNew,
                                  isFavorit: true,
                                  onFavoritTap: () => _hapusFavorit(item, index),
                                );
                              },
                            ),
                    ),
            ), // Expanded
          ],
        ), // Column
        ), // Container
        ), // Center
      ), // SafeArea
    ); // Scaffold
  }

  // ── APP BAR ───────────────────────────────────────────────────────────────
  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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
                    // Favorit Button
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
                  // Status Badge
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
                  if (isNew) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E6AFB),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        "Baru",
                        style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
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
}