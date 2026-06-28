import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:teknisiku/pages/user/cabang_jasa.dart';
import 'package:teknisiku/pages/user/cabang_produk.dart';
import 'package:teknisiku/service/cabang_service.dart';
import 'package:teknisiku/components/device_picker_modal.dart';
import 'package:teknisiku/pages/user/konsultasi.dart';
import 'package:teknisiku/pages/user/detail_toko_page.dart';
import 'package:teknisiku/service/cabangdetail_service.dart';
import 'package:teknisiku/service/favorit_service.dart';
import 'package:teknisiku/service/auth_service.dart';

class CabangDetailPage extends StatefulWidget {
  final String idCabang;

  const CabangDetailPage({super.key, required this.idCabang});

  @override
  State<CabangDetailPage> createState() => _CabangDetailPageState();
}

class _CabangDetailPageState extends State<CabangDetailPage> {
  final CabangService _cabangService = CabangService();
  final CabangDetailService _cabangDetailService = CabangDetailService();
  String _selectedTab = "Deskripsi";
  Map<String, dynamic>? _branchData;
  Map<String, dynamic>? _selectedDevice;
  bool _isLoading = true;
  List<dynamic> _reviewsList = [];
  double _rataRataSkor = 0.0;
  int _totalReviews = 0;
  double? _distanceInKm;
  bool _isLoadingDistance = false;
  int _persenPuas = 0;
  int _selectedRatingFilter = 0;
  List<dynamic> _jamOperasionalList = [];
  final FavoritService _favoritService = FavoritService();
  bool _isFavorit = false;
  bool _isLoadingFavorit = false;

  List<dynamic> get _filteredReviews {
    if (_selectedRatingFilter == 0) return _reviewsList;
    return _reviewsList.where((r) {
      final skor = (r as Map)['skor_review'];
      final rating = skor != null ? int.tryParse(skor.toString()) ?? 0 : 0;
      return rating == _selectedRatingFilter;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _fetchBranchDetail();
  }

  Future<void> _fetchBranchDetail() async {
    final data = await _cabangService.getCabangDetail(widget.idCabang);
    final status = await _cabangService.getBranchStatus(widget.idCabang);
    if (mounted) {
      setState(() {
        _branchData = data;
        if (status != null && data != null) {
          _branchData!['is_open'] = status['is_open'];
          _branchData!['is_libur'] = status['is_libur'];
          _branchData!['jam_buka'] = status['jam_buka'];
          _branchData!['jam_tutup'] = status['jam_tutup'];
        }
        _isLoading = false;
      });
    }
    _fetchDetailData();
    _calculateDistance();
    _fetchJamOperasional();
    _checkFavorit();
  }

  Future<void> _checkFavorit() async {
    final list = await _favoritService.getFavoritSaya();
    if (mounted) {
      setState(() {
        _isFavorit = list.any((f) => f['id_cabang']?.toString() == widget.idCabang);
      });
    }
  }

  Future<void> _toggleFavorit() async {
    setState(() => _isLoadingFavorit = true);
    bool success;
    if (_isFavorit) {
      success = await _favoritService.hapusFavorit(widget.idCabang);
    } else {
      success = await _favoritService.tambahFavorit(widget.idCabang);
    }
    if (mounted) {
      setState(() {
        if (success) _isFavorit = !_isFavorit;
        _isLoadingFavorit = false;
      });
    }
  }

  Future<void> _fetchJamOperasional() async {
    final idToko = _branchData?['id_toko']?.toString();
    if (idToko == null || idToko.isEmpty) return;
    final data = await _cabangService.getJamOperasionalByToko(idToko);
    if (mounted) {
      setState(() => _jamOperasionalList = data);
    }
  }

  Future<void> _fetchDetailData() async {
    final detail = await _cabangDetailService.getDetailCabang(widget.idCabang);
    if (mounted && detail != null) {
      setState(() {
        _reviewsList = detail['reviews'] ?? [];
        _rataRataSkor = double.tryParse(detail['rata_rata_skor']?.toString() ?? '0') ?? 0.0;
        _totalReviews = _reviewsList.length;
        _persenPuas = detail['persen_puas'] ?? 0;
        if (detail['nama_toko'] != null) {
          _branchData!['nama_toko'] = detail['nama_toko'];
        }
        if (detail['logo_toko'] != null) {
          _branchData!['logo_toko'] = detail['logo_toko'];
        }
        if (detail['deskripsi_toko'] != null) {
          _branchData!['deskripsi_toko'] = detail['deskripsi_toko'];
        }
      });
    }
  }

  Future<void> _calculateDistance() async {
    final gpsCoords = _branchData?['koordinat_gps']?.toString();
    if (gpsCoords == null || !gpsCoords.contains(',')) return;
    setState(() => _isLoadingDistance = true);
    try {
      final parts = gpsCoords.split(',');
      final branchLat = double.parse(parts[0].trim());
      final branchLng = double.parse(parts[1].trim());
      final position = await Geolocator.getCurrentPosition();
      final distance = Geolocator.distanceBetween(
        position.latitude, position.longitude,
        branchLat, branchLng,
      );
      if (mounted) {
        setState(() => _distanceInKm = distance / 1000);
      }
    } catch (e) {
      debugPrint("Error calculating distance: $e");
    } finally {
      if (mounted) setState(() => _isLoadingDistance = false);
    }
  }

  void _showDevicePicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => DevicePickerModal(
          scrollController: scrollController,
          onDeviceSelected: (device) {
            setState(() {
              _selectedDevice = device;
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF020C1B),
        body: Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00))),
      );
    }

    if (_branchData == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF020C1B),
        appBar: AppBar(
          backgroundColor: Colors.transparent, 
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: const Center(child: Text("Data cabang tidak ditemukan", style: TextStyle(color: Colors.white))),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: Stack(
        children: [
          // 1. KONTEN UTAMA DENGAN SCROLL VERTICAL
          Positioned.fill(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 180),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildImageHeader(_branchData!['gambar']),
                  Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTabs(),
                        const SizedBox(height: 16),
                        _buildTabContent(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. APP BAR (BACK & TITLE)
          _buildCustomAppBar(context),

          // 3. STICKY BOTTOM (SELECTOR & BUTTON)
          _buildStickyBottom(),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final tabs = ["Deskripsi", "jasa", "Produk"];
        final currentIndex = tabs.indexOf(_selectedTab);
        if (details.primaryVelocity! < 0 && currentIndex < tabs.length - 1) {
          setState(() => _selectedTab = tabs[currentIndex + 1]);
        } else if (details.primaryVelocity! > 0 && currentIndex > 0) {
          setState(() => _selectedTab = tabs[currentIndex - 1]);
        }
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _buildCurrentTab(),
      ),
    );
  }

  Widget _buildCurrentTab() {
    switch (_selectedTab) {
      case "jasa":
        return CabangJasaTab(
          key: const ValueKey("jasa"),
          idCabang: widget.idCabang,
          selectedDevice: _selectedDevice,
          onSelectDevice: _showDevicePicker,
        );
      case "Produk":
        return CabangKomponenTab(
          key: const ValueKey("produk"),
          idCabang: widget.idCabang,
          selectedDevice: _selectedDevice,
          onSelectDevice: _showDevicePicker,
        );
      default:
        return Column(
          key: const ValueKey("deskripsi"),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStoreInfo(),
            const SizedBox(height: 24),
            _buildOpeningHours(),
            const SizedBox(height: 28),
            _buildMapSection(),
            const SizedBox(height: 32),
            _buildReviewSection(),
          ],
        );
    }
  }

  // --- WIDGET HELPER ---

  Widget _buildImageHeader(String? imageUrl) {
    return Stack(
      children: [
        Container(
          height: 280,
          width: double.infinity,
          decoration: BoxDecoration(
            image: DecorationImage(
              image: NetworkImage(imageUrl ?? 'https://images.unsplash.com/photo-1588702547319-fce748db7070?q=80&w=800'),
              fit: BoxFit.cover,
            ),
          ),
        ),
        Positioned(
          bottom: 16,
          right: 16,
          child: GestureDetector(
            onTap: _isLoadingFavorit ? null : _toggleFavorit,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(color: Color(0xFF0A192F), shape: BoxShape.circle),
              child: _isLoadingFavorit
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Icon(_isFavorit ? Icons.favorite : Icons.favorite_border, color: _isFavorit ? Colors.red : Colors.white, size: 20),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomAppBar(BuildContext context) {
    final namaCabang = _branchData?['nama_cabang']?.toString() ?? "Detail Cabang";
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF020C1B), Colors.transparent],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(color: Colors.black38, shape: BoxShape.circle),
                  child: const Icon(Icons.arrow_back, color: Colors.white),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(namaCabang, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15), overflow: TextOverflow.ellipsis),
                ),
              ),
              const SizedBox(width: 36),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabs() {
    List<String> tabs = ["Deskripsi", "jasa", "Produk"];
    return Row(
      children: tabs.map((tab) {
        bool isSelected = _selectedTab == tab;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: InkWell(
              onTap: () => setState(() => _selectedTab = tab),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF1E6AFB) : const Color(0xFF0A192F),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: isSelected ? Colors.transparent : Colors.white12),
                ),
                child: Text(tab, style: TextStyle(color: isSelected ? Colors.white : Colors.white54, fontSize: 12)),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStoreInfo() {
    final namaToko = _branchData?['nama_toko']?.toString() ?? "Toko";
    final idToko = _branchData?['id_toko']?.toString() ?? "";
    final logoUrl = _branchData?['logo_toko']?.toString() ?? "";
    final deskripsiToko = _branchData?['deskripsi_toko']?.toString() ?? "";
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () {
            if (idToko.isNotEmpty) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DetailTokoPage(
                    idToko: idToko,
                    namaToko: namaToko,
                    logoUrl: logoUrl,
                    deskripsi: deskripsiToko,
                  ),
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Data toko tidak tersedia")),
              );
            }
          },
          child: Row(
            children: [
              const Icon(Icons.store, color: Color(0xFFFF8C00), size: 18),
              const SizedBox(width: 6),
              Text(namaToko, style: const TextStyle(color: Color(0xFFFF8C00), fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: Color(0xFFFF8C00), size: 16),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(_branchData!['nama_cabang'] ?? "Nama Cabang", style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _buildRatingRow(),
        const SizedBox(height: 12),
        Text(
          _branchData?['deskripsi_toko']?.toString() ?? _branchData?['deskripsi']?.toString() ?? "Cabang service terpercaya dengan teknisi berpengalaman. Kami melayani berbagai macam perbaikan perangkat Anda.", 
          style: const TextStyle(color: Colors.white54, fontSize: 12, height: 1.5)
        ),
      ],
    );
  }

  Widget _buildRatingRow() {
    final int fullStars = _rataRataSkor.floor();
    final bool hasHalf = _rataRataSkor - fullStars >= 0.5;
    final int emptyStars = 5 - fullStars - (hasHalf ? 1 : 0);
    return Row(
      children: [
        ...List.generate(fullStars, (i) => const Icon(Icons.star, color: Colors.orange, size: 16)),
        if (hasHalf) const Icon(Icons.star_half, color: Colors.orange, size: 16),
        ...List.generate(emptyStars, (i) => const Icon(Icons.star_border, color: Colors.orange, size: 16)),
        const SizedBox(width: 8),
        Text(_rataRataSkor.toStringAsFixed(1), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        const SizedBox(width: 4),
        Text("($_totalReviews Review)", style: const TextStyle(color: Colors.white38, fontSize: 12)),
      ],
    );
  }

  Widget _buildOpeningHours() {
    final isOpen = _branchData?['is_open'] == true;
    final isLibur = _branchData?['is_libur'] == true;
    final statusText = isLibur ? "Libur" : (isOpen ? "Buka" : "Tutup");
    final statusColor = isLibur ? Colors.red : (isOpen ? Colors.green : Colors.red);

    return Container(
      decoration: BoxDecoration(color: const Color(0xFF0A192F), borderRadius: BorderRadius.circular(12)),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          unselectedWidgetColor: Colors.white54,
          iconTheme: const IconThemeData(color: Colors.white54),
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Row(
            children: [
              const Text("Jam Buka", style: TextStyle(color: Colors.white, fontSize: 13)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(4)),
                child: Text(statusText, style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          children: _buildJamOperasionalChildren(),
        ),
      ),
    );
  }

  List<Widget> _buildJamOperasionalChildren() {
    const List<String> hariIndo = ["Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Minggu"];
    final String todayHari = hariIndo[DateTime.now().weekday - 1];

    return _jamOperasionalList.map((item) {
      final Map<String, dynamic> day = item as Map<String, dynamic>;
      final String hari = day['hari']?.toString() ?? "";
      final bool isToday = hari == todayHari;
      final bool isLiburHari = day['is_libur'] == true;
      final String buka = day['jam_buka']?.toString() ?? "";
      final String tutup = day['jam_tutup']?.toString() ?? "";
      final String jamStr = isLiburHari ? "Libur" : "${buka.length >= 5 ? buka.substring(0, 5) : "--:--"} - ${tutup.length >= 5 ? tutup.substring(0, 5) : "--:--"}";
      final Color dayColor = isLiburHari ? Colors.red : Colors.white;

      return Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isToday ? Colors.white.withValues(alpha: 0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            SizedBox(width: 65, child: Text(hari, style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: isToday ? FontWeight.bold : FontWeight.w500))),
            const Expanded(child: Divider(color: Colors.white10, thickness: 1, indent: 4, endIndent: 4)),
            const SizedBox(width: 8),
            Icon(isLiburHari ? Icons.block_rounded : Icons.access_time, color: dayColor, size: 13),
            const SizedBox(width: 6),
            Text(jamStr, style: TextStyle(color: dayColor, fontSize: 12)),
            if (isToday) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(color: const Color(0xFFFF8C00).withValues(alpha: 0.3), borderRadius: BorderRadius.circular(4)),
                child: const Text("Hari ini", style: TextStyle(color: Color(0xFFFF8C00), fontSize: 9, fontWeight: FontWeight.bold)),
              ),
            ],
          ],
        ),
      );
    }).toList();
  }

  Widget _buildMapSection() {
    LatLng? branchLocation;
    final String? gpsCoords = _branchData!['koordinat_gps'];
    
    if (gpsCoords != null && gpsCoords.contains(',')) {
      try {
        final parts = gpsCoords.split(',');
        branchLocation = LatLng(
          double.parse(parts[0].trim()),
          double.parse(parts[1].trim()),
        );
      } catch (e) {
        debugPrint("Error parsing GPS coords: $e");
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Alamat Toko", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (branchLocation != null) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => BranchMapPage(
                    location: branchLocation!,
                    branchName: _branchData!['nama_cabang'] ?? "Cabang",
                    address: _branchData!['alamat_lengkap'] ?? "",
                  ),
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Lokasi GPS tidak tersedia untuk cabang ini")),
              );
            }
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 160,
              width: double.infinity,
              color: Colors.white10,
              child: branchLocation != null 
                ? IgnorePointer(
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: branchLocation,
                        initialZoom: 15,
                        interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.teknisiku',
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: branchLocation,
                              width: 40,
                              height: 40,
                              child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                : const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.location_off, color: Colors.white24, size: 40),
                      SizedBox(height: 8),
                      Text("Koordinat tidak tersedia", style: TextStyle(color: Colors.white24, fontSize: 12)),
                    ],
                  ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.location_on, color: Colors.white38, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_branchData!['alamat_lengkap'] ?? "Alamat tidak tersedia", style: const TextStyle(color: Colors.white38, fontSize: 11)),
                  const SizedBox(height: 4),
                  _buildDistanceText(),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDistanceText() {
    if (_isLoadingDistance) {
      return const Row(
        children: [
          SizedBox(width: 12, height: 12, child: CircularProgressIndicator(color: Colors.white38, strokeWidth: 2)),
          SizedBox(width: 6),
          Text("Menghitung jarak...", style: TextStyle(color: Colors.white38, fontSize: 11)),
        ],
      );
    }
    if (_distanceInKm != null) {
      final distText = _distanceInKm! < 1
          ? "${(_distanceInKm! * 1000).toStringAsFixed(0)} m"
          : "${_distanceInKm!.toStringAsFixed(1)} km";
      return Text("📍 $distText dari kamu", style: const TextStyle(color: Color(0xFFFF8C00), fontSize: 11, fontWeight: FontWeight.w500));
    }
    return const SizedBox.shrink();
  }

  Widget _buildReviewSection() {
    final filtered = _filteredReviews;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Review", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        if (_totalReviews > 0) ...[
          _buildSatisfactionCard(),
          const SizedBox(height: 16),
          _buildRatingFilter(),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFF0A192F), borderRadius: BorderRadius.circular(12)),
              child: const Row(
                children: [
                  Icon(Icons.search_off, color: Colors.white24, size: 20),
                  SizedBox(width: 8),
                  Text("Tidak ada review dengan rating ini", style: TextStyle(color: Colors.white38, fontSize: 12)),
                ],
              ),
            )
          else
            ...filtered.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildReviewCard(r as Map<String, dynamic>),
            )),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFF0A192F), borderRadius: BorderRadius.circular(12)),
            child: const Row(
              children: [
                Icon(Icons.rate_review_outlined, color: Colors.white24, size: 24),
                SizedBox(width: 12),
                Text("Belum ada review", style: TextStyle(color: Colors.white38, fontSize: 12)),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRatingFilter() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(0, "Semua", showStar: false),
          const SizedBox(width: 6),
          ...List.generate(5, (i) {
            final rating = 5 - i;
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: _buildFilterChip(rating, rating.toString(), showStar: true),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildFilterChip(int value, String label, {bool showStar = false}) {
    final selected = _selectedRatingFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedRatingFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFF8C00) : const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? Colors.transparent : Colors.white12),
        ),
        child: showStar
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: TextStyle(color: selected ? Colors.white : Colors.white54, fontSize: 11, fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
                  const SizedBox(width: 2),
                  Icon(Icons.star, color: selected ? Colors.white : Colors.white54, size: 11),
                ],
              )
            : Text(label, style: TextStyle(color: selected ? Colors.white : Colors.white54, fontSize: 11, fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
      ),
    );
  }

  Widget _buildSatisfactionCard() {
    final bool puas = _persenPuas >= 50;
    final int displayPercent = puas ? _persenPuas : (100 - _persenPuas);
    final bgColor = puas ? const Color(0xFFFF8C00) : Colors.red;
    final icon = puas ? Icons.thumb_up : Icons.thumb_down;
    final label = puas ? "pelanggan puas" : "pelanggan tidak puas";
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 30),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("$displayPercent%", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              Text("dari $_totalReviews $label", style: const TextStyle(color: Colors.white, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(Map<String, dynamic> review) {
    final name = review['user']?.toString() ?? "User";
    final gambarProfile = review['gambar_profile']?.toString();
    final comment = review['comment']?.toString() ?? "";
    final skor = review['skor_review'];
    final int rating = skor != null ? (skor is int ? skor : (skor is double ? skor.round() : int.tryParse(skor.toString()) ?? 0)) : 0;
    final bool puas = rating > 2;
    final gambarReview = review['gambar_review']?.toString();
    final List<dynamic> layanan = review['layanan'] is List ? review['layanan'] : [];
    final List<dynamic> produk = review['produk'] is List ? review['produk'] : [];
    final List<String> items = [...layanan.cast<String>(), ...produk.cast<String>()];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF0A192F), borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.white12,
                backgroundImage: gambarProfile != null && gambarProfile.isNotEmpty ? NetworkImage(gambarProfile) : null,
                child: gambarProfile == null || gambarProfile.isEmpty ? const Icon(Icons.person, color: Colors.white38, size: 18) : null,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: puas ? Colors.orange.shade800 : Colors.red.shade800,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(puas ? "Puas" : "Tidak Puas", style: const TextStyle(color: Colors.white, fontSize: 10)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(5, (i) => Icon(
              i < rating ? Icons.star : Icons.star_border,
              color: Colors.orange,
              size: 14,
            )),
          ),
          if (gambarReview != null && gambarReview.isNotEmpty) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 120,
                height: 120,
                child: Image.network(gambarReview, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
              ),
            ),
          ],
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(comment, style: const TextStyle(color: Colors.white54, fontSize: 11)),
          ],
          if (items.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: items.take(3).map((item) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(4)),
                child: Text(item, style: const TextStyle(color: Colors.white54, fontSize: 9)),
              )).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStickyBottom() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 25), 
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, const Color(0xFF020C1B).withOpacity(0.95)],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_selectedTab == "Produk") ...[
              // _buildCheckoutBar(),
              const SizedBox(height: 12),
            ],
            _buildConsultationBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildConsultationBar() {
    final String deviceName = _selectedDevice?['nama'] ?? "Pilih Perangkat";
    final String deviceSub = _selectedDevice != null 
        ? "${_selectedDevice!['merk']} - ${_selectedDevice!['model']}"
        : "Klik untuk memilih";
    final bool isOpen = _branchData?['is_open'] == true && _branchData?['is_libur'] != true;
    final bool isLibur = _branchData?['is_libur'] == true;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: _showDevicePicker,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0A192F), 
              borderRadius: BorderRadius.circular(12), 
              border: Border.all(color: const Color(0xFF1E6AFB), width: 1.5)
            ),
            child: Row(
              children: [
                const Icon(Icons.laptop, color: Colors.white, size: 18),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(deviceName, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                      Text(deviceSub, style: const TextStyle(color: Colors.white54, fontSize: 10)),
                    ],
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down, color: Colors.white54),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (!isOpen && !isLibur)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: const Color.fromARGB(255, 72, 43, 0), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.orange.withValues(alpha: 0.3))),
            child: const Row(
              children: [
                Icon(Icons.access_time, color: Colors.orange, size: 14),
                SizedBox(width: 6),
                Expanded(child: Text("Toko sudah tutup, teknisi mungkin memerlukan waktu lebih untuk merespon", style: TextStyle(color: Colors.orange, fontSize: 10))),
              ],
            ),
          ),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: () async {
              final noTelp = AuthService.currentUserProfile?['no_telp']?.toString() ?? '';
              if (noTelp.trim().isEmpty) {
                _showNoTelpWarning();
                return;
              }

              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF8C00)),
                  ),
                ),
              );

              final userId = AuthService.currentUserProfile?['id_user'] ?? AuthService.currentUserProfile?['id'];
              bool hasPendingAjuan = false;
              bool hasPendingTeknisi = false;
              if (userId != null) {
                try {
                  final response = await AuthService().supabase
                      .from('cabang')
                      .select('id_cabang')
                      .eq('id_owner', userId)
                      .neq('status_approval', 'banned')
                      .limit(1)
                      .maybeSingle();
                  hasPendingAjuan = response != null;
                } catch (e) {
                  debugPrint("Error check pending ajuan: $e");
                }

                try {
                  final responseTeknisi = await AuthService().supabase
                      .from('teknisi')
                      .select('id_teknisi')
                      .eq('id_user', userId)
                      .limit(1)
                      .maybeSingle();
                  hasPendingTeknisi = responseTeknisi != null;
                } catch (e) {
                  debugPrint("Error check pending teknisi: $e");
                }
              }

              if (context.mounted) {
                Navigator.pop(context); // Tutup loading

                if (hasPendingAjuan || hasPendingTeknisi) {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: const Color(0xFF0A192F),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      title: const Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 24),
                          SizedBox(width: 12),
                          Expanded(child: Text("Akses Ditolak", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
                        ],
                      ),
                      content: const Text(
                        "Anda tidak dapat melakukan konsultasi karena sedang memiliki pengajuan kemitraan yang sedang diproses.",
                        style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text("MENGERTI", style: TextStyle(color: Color(0xFFFF8C00), fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  );
                  return;
                }

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => KonsultasiPage(
                      idCabang: widget.idCabang,
                      initialDeviceId: _selectedDevice?['id_perangkat'],
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            label: Text(isLibur ? "Konsultasi (akan diproses setelah libur)" : "Konsultasi dengan teknisi", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            style: ElevatedButton.styleFrom(
              backgroundColor: isOpen ? const Color(0xFFFF8C00) : Colors.grey.shade700,
              foregroundColor: Colors.white,
              elevation: 5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  void _showNoTelpWarning() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.phone_missed, color: Color(0xFFFF8C00), size: 24),
            SizedBox(width: 12),
            Expanded(child: Text("Nomor Telepon Diperlukan", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
          ],
        ),
        content: const Text(
          "Anda harus memiliki nomor telepon yang terdaftar sebelum dapat melakukan konsultasi.\n\nSilakan perbarui profil Anda untuk menambahkan nomor telepon.",
          style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("MENGERTI", style: TextStyle(color: Color(0xFFFF8C00), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E6AFB),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10)],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text("Checkout", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          const SizedBox(
            height: 20,
            child: VerticalDivider(color: Colors.white54, thickness: 1),
          ),
          const Text("Rp. 0", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(12)),
            child: const Text("0 Item", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

// --- FULL SCREEN MAP PAGE ---
class BranchMapPage extends StatefulWidget {
  final LatLng location;
  final String branchName;
  final String address;

  const BranchMapPage({
    super.key,
    required this.location,
    required this.branchName,
    required this.address,
  });

  @override
  State<BranchMapPage> createState() => _BranchMapPageState();
}

class _BranchMapPageState extends State<BranchMapPage> {
  final MapController _mapController = MapController();
  bool _isLoadingLocation = false;
  List<LatLng> _routePoints = [];
  bool _isLoadingRoute = false;

  @override
  void initState() {
    super.initState();
    // Opsional: Langsung ambil rute saat halaman terbuka jika lokasi user sudah ada
    // Untuk saat ini kita buatkan fungsi khusus agar user bisa menekan tombol 'Tampilkan Rute'
  }

  Future<void> _fetchRoute() async {
    setState(() => _isLoadingRoute = true);
    try {
      // 1. Dapatkan lokasi saat ini
      Position position = await Geolocator.getCurrentPosition();
      LatLng userLoc = LatLng(position.latitude, position.longitude);

      // 2. Request ke OSRM
      final url = 'http://router.project-osrm.org/route/v1/driving/'
          '${userLoc.longitude},${userLoc.latitude};'
          '${widget.location.longitude},${widget.location.latitude}'
          '?overview=full&geometries=geojson';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List coords = data['routes'][0]['geometry']['coordinates'];

        setState(() {
          _routePoints = coords.map((c) => LatLng(c[1].toDouble(), c[0].toDouble())).toList();
        });

        // Zoom peta agar mencakup seluruh rute
        if (_routePoints.isNotEmpty) {
          _fitRoute();
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal mengambil rute: $e")),
      );
    } finally {
      setState(() => _isLoadingRoute = false);
    }
  }

  void _fitRoute() {
    if (_routePoints.isEmpty) return;
    
    var bounds = LatLngBounds.fromPoints(_routePoints);
    _mapController.fitCamera(
      CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(50)),
    );
  }

  Future<void> _goToMyLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      Position position = await Geolocator.getCurrentPosition();
      LatLng userLoc = LatLng(position.latitude, position.longitude);
      _mapController.move(userLoc, 15);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal mengambil lokasi: $e")),
      );
    } finally {
      setState(() => _isLoadingLocation = false);
    }
  }

  Future<void> _openExternalMap() async {
    final url = 'https://www.google.com/maps/dir/?api=1&destination=${widget.location.latitude},${widget.location.longitude}';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal membuka Google Maps")),
      );
    }
  }

  Future<void> _openOtherMap() async {
    final url = 'geo:${widget.location.latitude},${widget.location.longitude}?q=${widget.location.latitude},${widget.location.longitude}(${widget.branchName})';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tidak ada aplikasi peta yang ditemukan")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF020C1B),
        title: Text(widget.branchName, style: const TextStyle(color: Colors.white, fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_routePoints.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_all, color: Colors.white),
              onPressed: () => setState(() => _routePoints = []),
              tooltip: "Hapus Rute",
            )
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: widget.location,
              initialZoom: 15,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.teknisiku',
              ),
              // Layer Polyline (Garis Rute)
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      strokeWidth: 5,
                      color: const Color(0xFF1E6AFB),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: widget.location,
                    width: 50,
                    height: 50,
                    child: const Icon(Icons.location_on, color: Colors.red, size: 50),
                  ),
                ],
              ),
            ],
          ),
          
          // Tombol Aksi di Kanan Atas (Tampilkan Rute Langsung)
          Positioned(
            top: 16,
            right: 16,
            child: FloatingActionButton.extended(
              heroTag: "btn_rute",
              backgroundColor: const Color(0xFFFF8C00),
              onPressed: _isLoadingRoute ? null : _fetchRoute,
              label: _isLoadingRoute 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text("Tampilkan Rute", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
              icon: const Icon(Icons.navigation, color: Colors.white, size: 18),
            ),
          ),

          // Current Location Button
          Positioned(
            bottom: 110,
            right: 16,
            child: FloatingActionButton(
              heroTag: "btn_myloc",
              backgroundColor: const Color(0xFF1E6AFB),
              onPressed: _isLoadingLocation ? null : _goToMyLocation,
              child: _isLoadingLocation 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.my_location, color: Colors.white),
            ),
          ),

          // Action Buttons
          Positioned(
            bottom: 24,
            left: 16,
            right: 16,
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _openExternalMap,
                    icon: const Icon(Icons.directions, color: Colors.white, size: 18),
                    label: const Text("Google Maps", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E6AFB),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _openOtherMap,
                    icon: const Icon(Icons.map, color: Colors.white, size: 18),
                    label: const Text("Peta Lainnya", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF8C00),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
