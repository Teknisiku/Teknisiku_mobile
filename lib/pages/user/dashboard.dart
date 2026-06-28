import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:teknisiku/service/dashboard_service.dart';
import 'package:teknisiku/service/favorit_service.dart';
import 'package:teknisiku/pages/user/cabang_detail.dart';
import 'package:teknisiku/pages/user/detail_toko_page.dart';
import 'package:teknisiku/pages/user/toko_lengkap.dart';
import 'package:teknisiku/service/notification_service.dart';
import 'package:teknisiku/pages/user/notification_page.dart';
import 'package:teknisiku/pages/user/daftar_cabang.dart';

class DashboardPage extends StatefulWidget {
  final Function(int)? onSwitchTab;
  const DashboardPage({super.key, this.onSwitchTab});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final DashboardService _dashboardService = DashboardService();
  final FavoritService _favoritService = FavoritService();
  String _selectedFilter = "Terdekat";
  late Future<Map<String, dynamic>?> _profileFuture;
  late Future<List<Map<String, dynamic>>> _brandsFuture; 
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
    _profileFuture = _dashboardService.getUserProfile();
    _brandsFuture = _dashboardService.getGroupedBrands(); 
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
    List<Map<String, dynamic>> branches = await _dashboardService.getNearbyBranches(filter: _selectedFilter, searchQuery: _searchQuery);
    
    // Ambil status buka/tutup untuk semua cabang
    final statusMap = await _dashboardService.getBranchStatusMap();
    for (var branch in branches) {
      final idCabang = branch['id_cabang']?.toString() ?? '';
      final status = statusMap[idCabang];
      branch['is_open'] = status?['is_open'] ?? false;
      branch['is_libur'] = status?['is_libur'] ?? false;
    }

    // Selalu coba ambil posisi jika filter Terdekat atau jika ingin menampilkan jarak di card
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
            branch['distance'] = distance / 1000; // simpan dalam km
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
      } else if (_selectedFilter == "Terbaru") {
        branches.sort((a, b) {
          final dateA = DateTime.tryParse(a['created_at']?.toString() ?? '') ?? DateTime(2000);
          final dateB = DateTime.tryParse(b['created_at']?.toString() ?? '') ?? DateTime(2000);
          return dateB.compareTo(dateA);
        });
      }
    }

    return branches;
  }

  Future<Position?> _getCurrentPosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted && _selectedFilter == "Terdekat") {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Harap aktifkan GPS untuk fitur Terdekat')));
      }
      return null;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted && _selectedFilter == "Terdekat") {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Izin lokasi ditolak, filter Terdekat tidak optimal')));
        }
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted && _selectedFilter == "Terdekat") {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Izin lokasi diblokir permanen')));
      }
      return null;
    }

    return await Geolocator.getCurrentPosition();
  }

  void _refreshData() {
    setState(() {
      _initData();
    });
  }
  final NotificationService _notifService = NotificationService();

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
                        const SizedBox(height: 24),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _buildSectionTitle(
                            "Cari Cabang Brand",
                            onSeeAllTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const TokoLengkapPage()),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildHorizontalBranches(), 
                        const SizedBox(height: 20),
                        _buildSearchBar(),
                        const SizedBox(height: 12),
                        _buildFilterSection(),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _buildSectionTitle(
                            "Untuk Anda",
                            onSeeAllTap: () {
                              if (widget.onSwitchTab != null) {
                                widget.onSwitchTab!(1);
                              } else {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const DaftarCabangPage()),
                                );
                              }
                            },
                          ),
                        ),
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

  // --- HEADER (FIXED) ---
  // Di dalam _DashboardPageState
Widget _buildHeader() {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: FutureBuilder<Map<String, dynamic>?>(
      future: _profileFuture,
      builder: (context, profileSnapshot) {
        String name = "User";
        String? avatarUrl;
        
        if (profileSnapshot.connectionState == ConnectionState.done && profileSnapshot.hasData) {
          name = profileSnapshot.data!['nama'] ?? profileSnapshot.data!['nama_lengkap'] ?? "User";
          avatarUrl = profileSnapshot.data!['gambar_profile'];
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFF1E6AFB),
                  backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty) ? NetworkImage(avatarUrl) : null,
                  child: (avatarUrl == null || avatarUrl.isEmpty) ? const Icon(Icons.person, color: Colors.white) : null,
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Selamat Pagi,", style: TextStyle(color: Colors.grey, fontSize: 11)),
                    Text(name, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
            // Realtime Notification Badge
            StreamBuilder<List<Map<String, dynamic>>>(
              stream: _notifService.getNotificationStream(),
              builder: (context, snapshot) {
                final unreadCount = snapshot.data?.where((n) => n['is_read'] == false).length ?? 0;
                
                return IconButton(
                  onPressed: () => Navigator.push(
                    context, 
                    MaterialPageRoute(builder: (context) => const NotificationPage())
                  ),
                  icon: Badge(
                    isLabelVisible: unreadCount > 0,
                    label: Text('$unreadCount', style: const TextStyle(fontSize: 10)),
                    backgroundColor: Colors.red,
                    child: const Icon(Icons.notifications_active_outlined, color: Color(0xFFFF8C00), size: 28),
                  ),
                );
              },
            ),
          ],
        );
      },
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
              setState(() {
                _searchQuery = value;
              });
              _loadBranches();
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

  Widget _buildHorizontalBranches() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _brandsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(height: 195, child: Center(child: CircularProgressIndicator(color: Color(0xFF1E6AFB))));
        }

        final brands = snapshot.data ?? [];
        if (brands.isEmpty) {
          return const SizedBox(height: 195, child: Center(child: Text("Tidak ada brand ditemukan", style: TextStyle(color: Colors.white60, fontSize: 12))));
        }

        return SizedBox(
          height: 195, 
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 20, right: 5),
            itemCount: brands.length,
            physics: const BouncingScrollPhysics(),
            itemBuilder: (context, index) {
              final item = brands[index];
              
              String logoUrlResult = (item['logo_toko'] ?? item['logo_url'] ?? '').toString();

              return _buildHeroCard(
                idToko: (item['id_toko'] ?? item['id'] ?? '').toString(),
                title: (item['nama_toko_asli'] ?? item['nama_toko'] ?? item['nama_cabang'] ?? 'Jakarta Service Center').toString(),
                rating: (item['rating'] ?? '4.5').toString(),
                reviewCount: (item['review_count'] ?? '153').toString(),
                logoUrl: logoUrlResult,
                totalToko: (item['total_toko'] ?? '3').toString(), 
                deskripsi: (item['deskripsi'] ?? '').toString(), 
                bgImage: (item['gambar'] ?? '').toString(),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildHeroCard({
    required String idToko,
    required String title,
    required String rating,
    required String reviewCount,
    required String logoUrl,
    required String totalToko,
    required String deskripsi,
    required String bgImage,
  }) {
    return GestureDetector(
      onTap: () => _navigateToDetail(idToko, title, logoUrl, deskripsi),
      child: Container(
        width: 275,
        margin: const EdgeInsets.only(right: 15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          shape: BoxShape.rectangle,
          color: bgImage.isEmpty ? const Color(0xFF0A192F) : null,
          image: bgImage.isNotEmpty
              ? DecorationImage(
                  image: NetworkImage(bgImage),
                  fit: BoxFit.cover,
                )
              : null,
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [Colors.black.withOpacity(0.9), Colors.black.withOpacity(0.25)],
            ),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                width: 42,
                height: 42,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white, 
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))
                  ]
                ),
                padding: const EdgeInsets.all(6),
                child: (logoUrl.isNotEmpty && (logoUrl.startsWith('http') || logoUrl.contains('supabase')))
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.network(
                          logoUrl, 
                          fit: BoxFit.cover, 
                          errorBuilder: (_, __, ___) => const Icon(Icons.storefront, size: 22, color: Color(0xFF1E6AFB)),
                        ),
                      )
                    : const Icon(Icons.storefront, size: 22, color: Color(0xFF1E6AFB)),
              ),
              Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.star_rounded, color: Color(0xFFFF8C00), size: 14),
                  Text(" $rating ($reviewCount Review)", style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w500)),
                  const Text("  |  ", style: TextStyle(color: Colors.white30, fontSize: 10)),
                  const Icon(Icons.storefront_rounded, color: Color(0xFF1E6AFB), size: 12),
                  Expanded(
                    child: Text(" $totalToko Cabang Tersedia", style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => _navigateToDetail(idToko, title, logoUrl, deskripsi),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: const Color(0xFF1E6AFB).withValues(alpha: 0.80),
                    side: const BorderSide(color: Color(0xFF1E6AFB), width: 1),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("Pelajari lebih lanjut", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward_ios, size: 10, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSliverVerticalShopGrid() {
    if (_isLoadingBranches) {
      return const SliverToBoxAdapter(
        child: Center(child: CircularProgressIndicator(color: Color(0xFF1E6AFB))),
      );
    }

    if (_branchesList.isEmpty) {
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
                final item = _branchesList[index];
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
              childCount: _branchesList.length,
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

  void _navigateToDetail(String idToko, String namaToko, String logoUrl, String deskripsi) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailTokoPage(
          idToko: idToko,
          namaToko: namaToko,
          logoUrl: logoUrl,
          deskripsi: deskripsi,
        ),
      ),
    );
  }
}