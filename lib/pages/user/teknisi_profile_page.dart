import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:teknisiku/pages/user/cabang_detail.dart';
import 'package:teknisiku/service/teknisi_service.dart';

class TeknisiProfilePage extends StatelessWidget {
  final String idTeknisi;
  const TeknisiProfilePage({super.key, required this.idTeknisi});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: TeknisiService().getDetailTeknisi(idTeknisi),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF1E6AFB)),
            );
          }

          final data = snapshot.data;
          if (data == null) {
            return SafeArea(
              child: Column(
                children: [
                  _buildAppBarStatic(context),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Data teknisi tidak ditemukan',
                        style: TextStyle(color: Colors.white54),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          // ── Ekstrak data ──────────────────────────────────────────────
          final pengguna = (data['_pengguna'] is Map)
              ? Map<String, dynamic>.from(data['_pengguna'] as Map)
              : <String, dynamic>{};
          final cabang = (data['_cabang'] is Map)
              ? Map<String, dynamic>.from(data['_cabang'] as Map)
              : <String, dynamic>{};

          final nama = pengguna['nama']?.toString() ?? 'Teknisi';
          final email = pengguna['email']?.toString() ?? '-';
          final noTelp = pengguna['no_telp']?.toString() ?? 'Nomor belum didaftarkan';
          final foto = pengguna['gambar_profile']?.toString();
          final deskripsi = data['deskripsi']?.toString() ?? '';
          final namaCabang = cabang['nama_cabang']?.toString() ?? '-';
          final alamat = cabang['alamat_lengkap']?.toString() ?? '-';
          final idCabang = data['id_cabang']?.toString() ?? '';
          final jamOperasionalHariIni =
              data['jam_operasional_formatted']?.toString() ?? '08:00 - 17:00';

          // ── Parse koordinat_gps (format: "lat,lng") ───────────────────
          final koordinatGps = cabang['koordinat_gps']?.toString() ?? '';
          double? lat;
          double? lng;
          if (koordinatGps.contains(',')) {
            final parts = koordinatGps.split(',');
            lat = double.tryParse(parts[0].trim());
            lng = double.tryParse(parts[1].trim());
          }

          // ── Parse jam operasional 7 hari ──────────────────────────────
          List<dynamic> listJamRaw = [];
          if (data['jam_operasional_list'] is List) {
            listJamRaw = data['jam_operasional_list'] as List;
          }

          final Map<String, String> mapJamKerja = {};
          for (var item in listJamRaw) {
            if (item is Map) {
              final hari = item['hari']?.toString().toLowerCase() ?? '';
              final buka = item['jam_buka']?.toString().substring(0, 5) ?? '08:00';
              final tutup = item['jam_tutup']?.toString().substring(0, 5) ?? '17:00';
              final isLibur = item['is_libur'] ?? false;
              mapJamKerja[hari] = isLibur ? 'Libur' : '$buka - $tutup';
            }
          }

          return SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _buildAppBarStatic(context),
                  const SizedBox(height: 12),

                  // ── Avatar & Nama ──────────────────────────────────────
                  Column(
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 48,
                            backgroundColor: const Color(0xFF0A192F),
                            backgroundImage: (foto != null && foto.isNotEmpty)
                                ? NetworkImage(foto)
                                : null,
                            child: (foto == null || foto.isEmpty)
                                ? const Icon(Icons.person,
                                    color: Colors.white54, size: 40)
                                : null,
                          ),
                          Positioned(
                            bottom: 4,
                            right: 4,
                            child: Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF8C00),
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: const Color(0xFF020C1B), width: 2),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        nama,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Teknisi',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // ── Konten Utama ───────────────────────────────────────
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A192F),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tentang Teknisi',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Deskripsi
                        _buildSection(
                          'Deskripsi Saya',
                          deskripsi.isNotEmpty
                              ? Text(deskripsi,
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 13))
                              : const Text('Belum ada deskripsi.',
                                  style: TextStyle(
                                      color: Colors.white38, fontSize: 13)),
                        ),

                        const SizedBox(height: 16),

                        // Kontak
                        _buildSection(
                          'Kontak Saya',
                          Column(
                            children: [
                              const SizedBox(height: 8),
                              _buildKontakTile(
                                icon: Icons.phone,
                                label: 'Nomor telpon',
                                value: noTelp,
                              ),
                              _buildKontakTile(
                                icon: Icons.email_outlined,
                                label: 'Email',
                                value: email,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Tempat Kerja
                        _buildSection(
                          'Tempat Saya Kerja',
                          Column(
                            children: [
                              const SizedBox(height: 8),

                              // 1. Nama Cabang
                              GestureDetector(
                                onTap: () {
                                  if (idCabang.isNotEmpty) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => CabangDetailPage(
                                            idCabang: idCabang),
                                      ),
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content:
                                            Text('ID Cabang tidak ditemukan'),
                                        backgroundColor: Colors.redAccent,
                                      ),
                                    );
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF8C00),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.home_work_outlined,
                                          color: Colors.white, size: 20),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text('Toko Kerja',
                                                style: TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 11)),
                                            Text(namaCabang,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                )),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.arrow_forward_ios,
                                          color: Colors.white, size: 14),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 12),

                              // 2. Jam Operasional (Desain Cabang Detail)
                              _buildExpansionJamOperasional(context, cabang, listJamRaw, jamOperasionalHariIni),

                              const SizedBox(height: 12),

                              // 3. Peta Preview (klik → full map page)
                              if (lat != null && lng != null) ...[
                                GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => _FullMapPage(
                                          lat: lat!,
                                          lng: lng!,
                                          namaToko: namaCabang,
                                          alamat: alamat,
                                        ),
                                      ),
                                    );
                                  },
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Stack(
                                      children: [
                                        SizedBox(
                                          height: 160,
                                          child: IgnorePointer(
                                            child: FlutterMap(
                                              options: MapOptions(
                                                initialCenter: LatLng(lat, lng),
                                                initialZoom: 15,
                                                interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                                              ),
                                              children: [
                                                TileLayer(
                                                  urlTemplate:
                                                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                                  userAgentPackageName:
                                                      'com.example.teknisiku',
                                                ),
                                                MarkerLayer(
                                                  markers: [
                                                    Marker(
                                                      point: LatLng(lat, lng),
                                                      width: 36,
                                                      height: 36,
                                                      child: const Icon(
                                                          Icons.location_on,
                                                          color: Colors.red,
                                                          size: 36),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          bottom: 8,
                                          right: 8,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: Colors.black54,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.open_in_full,
                                                    color: Colors.white,
                                                    size: 12),
                                                SizedBox(width: 4),
                                                Text('Buka peta',
                                                    style: TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 11)),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],

                              // 4. Alamat Toko
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0A192F),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.white10),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.location_on,
                                        color: Colors.white38, size: 16),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        alamat,
                                        style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 13),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRowHari(String hari, String jam) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(hari,
              style: const TextStyle(color: Colors.white54, fontSize: 12)),
          Text(jam,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildAppBarStatic(BuildContext context) {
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
              child: const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 15),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'Profile Teknisi',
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

  Widget _buildSection(String title, Widget content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            )),
        const SizedBox(height: 8),
        content,
      ],
    );
  }

  Widget _buildKontakTile({
    required IconData icon,
    required String label,
    required String value,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF101D35),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white60, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: Colors.white38, fontSize: 11)),
                  Text(value,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpansionJamOperasional(BuildContext context, Map<String, dynamic> cabang, List<dynamic> listJamRaw, String fallbackJam) {
    final isOpen = cabang['is_open'] == true || (cabang['status']?.toString().toLowerCase() != 'tutup' && cabang['status']?.toString().toLowerCase() != 'libur');
    final isLibur = cabang['is_libur'] == true || cabang['status']?.toString().toLowerCase() == 'libur';
    final statusText = isLibur ? "Libur" : (isOpen ? "Buka" : "Tutup");
    final statusColor = isLibur ? Colors.red : (isOpen ? Colors.green : Colors.red);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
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
          leading: const Icon(Icons.access_time_filled, color: Colors.white54, size: 18),
          title: Row(
            children: [
              const Text("Jam Buka Toko", style: TextStyle(color: Colors.white, fontSize: 13)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: statusColor.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                child: Text(statusText, style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          children: _buildJamOperasionalChildren(listJamRaw, fallbackJam),
        ),
      ),
    );
  }

  List<Widget> _buildJamOperasionalChildren(List<dynamic> listJamRaw, String fallbackJam) {
    const List<String> hariIndo = ["Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Minggu"];
    final String todayHari = hariIndo[DateTime.now().weekday - 1];

    return hariIndo.map((dayName) {
      Map<String, dynamic>? dayData;
      for (var element in listJamRaw) {
        if (element is Map && element['hari']?.toString().toLowerCase() == dayName.toLowerCase()) {
          dayData = Map<String, dynamic>.from(element);
          break;
        }
      }

      final bool isToday = dayName == todayHari;
      bool isLiburHari = false;
      String jamStr = fallbackJam;

      if (dayData != null) {
        isLiburHari = dayData['is_libur'] == true;
        final String buka = dayData['jam_buka']?.toString() ?? "";
        final String tutup = dayData['jam_tutup']?.toString() ?? "";
        jamStr = isLiburHari
            ? "Libur"
            : "${buka.length >= 5 ? buka.substring(0, 5) : "--:--"}-"
                "${tutup.length >= 5 ? tutup.substring(0, 5) : "--:--"}";
      }

      final Color dayColor = isLiburHari ? Colors.red : Colors.white;

      return Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isToday ? Colors.white.withOpacity(0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 65,
              child: Text(
                dayName,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ),
            const Expanded(child: Divider(color: Colors.white10, thickness: 1, indent: 4, endIndent: 4)),
            const SizedBox(width: 8),
            Icon(isLiburHari ? Icons.block_rounded : Icons.access_time, color: dayColor, size: 13),
            const SizedBox(width: 6),
            Text(jamStr, style: TextStyle(color: dayColor, fontSize: 12)),
            if (isToday) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(color: const Color(0xFFFF8C00).withOpacity(0.3), borderRadius: BorderRadius.circular(4)),
                child: const Text("Hari ini", style: TextStyle(color: Color(0xFFFF8C00), fontSize: 9, fontWeight: FontWeight.bold)),
              ),
            ],
          ],
        ),
      );
    }).toList();
  }
}


// ══════════════════════════════════════════════════════════════════════════════
// HALAMAN FULL MAP (Desain & Mekanisme disamakan dengan BranchMapPage)
// ══════════════════════════════════════════════════════════════════════════════

class _FullMapPage extends StatefulWidget {
  final double lat;
  final double lng;
  final String namaToko;
  final String alamat;

  const _FullMapPage({
    required this.lat,
    required this.lng,
    required this.namaToko,
    required this.alamat,
  });

  @override
  State<_FullMapPage> createState() => _FullMapPageState();
}

class _FullMapPageState extends State<_FullMapPage> {
  final MapController _mapController = MapController();
  List<LatLng> _routePoints = [];
  bool _isLoadingRoute = false;
  bool _isLoadingLocation = false;

  Future<void> _fetchRoute() async {
    setState(() => _isLoadingRoute = true);
    try {
      Position position = await Geolocator.getCurrentPosition();
      LatLng userLoc = LatLng(position.latitude, position.longitude);

      final url = 'http://router.project-osrm.org/route/v1/driving/'
          '${userLoc.longitude},${userLoc.latitude};'
          '${widget.lng},${widget.lat}'
          '?overview=full&geometries=geojson';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List coords = data['routes'][0]['geometry']['coordinates'];

        setState(() {
          _routePoints = coords.map((c) => LatLng(c[1].toDouble(), c[0].toDouble())).toList();
        });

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

  Future<void> _bukaGoogleMaps() async {
    final url = 'https://www.google.com/maps/dir/?api=1&destination=${widget.lat},${widget.lng}';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal membuka Google Maps")),
      );
    }
  }

  Future<void> _bukaBottomSheetPilihan() async {
    final url = 'geo:${widget.lat},${widget.lng}?q=${widget.lat},${widget.lng}(${widget.namaToko})';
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
    final destination = LatLng(widget.lat, widget.lng);

    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF020C1B),
        title: Text(widget.namaToko, style: const TextStyle(color: Colors.white, fontSize: 16)),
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
              initialCenter: destination,
              initialZoom: 15,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.teknisiku',
              ),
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
                    point: destination,
                    width: 50,
                    height: 50,
                    child: const Icon(Icons.location_on, color: Colors.red, size: 50),
                  ),
                ],
              ),
            ],
          ),
          
          // Route button in top right
          Positioned(
            top: 16,
            right: 16,
            child: FloatingActionButton.extended(
              heroTag: "btn_rute_teknisi",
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
              heroTag: "btn_myloc_teknisi",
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
                    onPressed: _bukaGoogleMaps,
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
                    onPressed: _bukaBottomSheetPilihan,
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