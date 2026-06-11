import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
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
                        _buildDotSection(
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
                        _buildDotSection(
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
                        _buildDotSection(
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
                                            const Text('Toko Teknisi',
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

                              // 2. Jam Operasional Expandable
                              Theme(
                                data: Theme.of(context).copyWith(
                                  dividerColor: Colors.transparent,
                                  splashColor: Colors.transparent,
                                  highlightColor: Colors.transparent,
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF101D35),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: ExpansionTile(
                                    iconColor: Colors.white54,
                                    collapsedIconColor: Colors.white54,
                                    tilePadding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 2),
                                    leading: const Icon(
                                        Icons.access_time_filled,
                                        color: Colors.white54,
                                        size: 16),
                                    title: Transform.translate(
                                      offset: const Offset(-16, 0),
                                      child: const Text(
                                        'Jam Operasional Toko',
                                        style: TextStyle(
                                            color: Colors.white38,
                                            fontSize: 11),
                                      ),
                                    ),
                                    subtitle: Transform.translate(
                                      offset: const Offset(-16, 0),
                                      child: Text(
                                        jamOperasionalHariIni,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(
                                            left: 14, right: 14, bottom: 12),
                                        child: Column(
                                          children: [
                                            const Divider(
                                                color: Colors.white12,
                                                height: 1),
                                            const SizedBox(height: 8),
                                            _buildRowHari('Senin', mapJamKerja['senin'] ?? jamOperasionalHariIni),
                                            _buildRowHari('Selasa', mapJamKerja['selasa'] ?? jamOperasionalHariIni),
                                            _buildRowHari('Rabu', mapJamKerja['rabu'] ?? jamOperasionalHariIni),
                                            _buildRowHari('Kamis', mapJamKerja['kamis'] ?? jamOperasionalHariIni),
                                            _buildRowHari('Jumat', mapJamKerja['jumat'] ?? jamOperasionalHariIni),
                                            _buildRowHari('Sabtu', mapJamKerja['sabtu'] ?? jamOperasionalHariIni),
                                            _buildRowHari('Minggu', mapJamKerja['minggu'] ?? jamOperasionalHariIni),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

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
                                    borderRadius: BorderRadius.circular(10),
                                    child: Stack(
                                      children: [
                                        SizedBox(
                                          height: 160,
                                          child: IgnorePointer(
                                            child: FlutterMap(
                                              options: MapOptions(
                                                initialCenter: LatLng(lat, lng),
                                                initialZoom: 15,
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
                                                          Icons.location_pin,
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
                                  color: const Color(0xFF101D35),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.location_on,
                                        color: Colors.white54, size: 16),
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

  Widget _buildDotSection(String title, Widget content) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  )),
              const SizedBox(height: 4),
              content,
            ],
          ),
        ),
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
}

// ══════════════════════════════════════════════════════════════════════════════
// HALAMAN FULL MAP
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

  // ── Buka Google Maps dengan rute ──────────────────────────────────────────
  Future<void> _bukaGoogleMaps() async {
    // Coba buka app Google Maps langsung (intent Android)
    final appUrl = Uri.parse(
        'google.navigation:q=${widget.lat},${widget.lng}&mode=d');
    final webUrl = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=${widget.lat},${widget.lng}&travelmode=driving');

    if (await canLaunchUrl(appUrl)) {
      await launchUrl(appUrl, mode: LaunchMode.externalApplication);
    } else if (await canLaunchUrl(webUrl)) {
      await launchUrl(webUrl, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak bisa membuka Google Maps'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  // ── Buka Gojek dengan destinasi ───────────────────────────────────────────
  Future<void> _bukaGojek() async {
    // Deep link Gojek — langsung set destinasi GoCar/GoRide
    final gojekUrl = Uri.parse(
        'gojek://hahalolo?lat=${widget.lat}&long=${widget.lng}&name=${Uri.encodeComponent(widget.namaToko)}');
    // Fallback: buka Play Store Gojek
    final fallbackUrl = Uri.parse(
        'https://play.google.com/store/apps/details?id=com.gojek.app');

    if (await canLaunchUrl(gojekUrl)) {
      await launchUrl(gojekUrl, mode: LaunchMode.externalApplication);
    } else {
      // Fallback: coba URL scheme lain yang lebih umum
      final altUrl = Uri.parse(
          'https://www.gojek.com/en-id/?utm_source=external&lat=${widget.lat}&lng=${widget.lng}');
      if (await canLaunchUrl(altUrl)) {
        await launchUrl(altUrl, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(fallbackUrl)) {
        await launchUrl(fallbackUrl, mode: LaunchMode.externalApplication);
      }
    }
  }

  // ── Bottom sheet pilihan ──────────────────────────────────────────────────
  void _bukaBottomSheetPilihan() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0A192F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text(
                'Buka dengan aplikasi',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),

              // Google Maps option
              _buildAppOption(
                logoWidget: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    'https://upload.wikimedia.org/wikipedia/commons/thumb/b/bd/Google_Maps_Logo_2020.svg/512px-Google_Maps_Logo_2020.svg.png',
                    width: 42,
                    height: 42,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF4285F4),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.map, color: Colors.white, size: 22),
                    ),
                  ),
                ),
                label: 'Google Maps',
                subtitle: 'Navigasi dengan rute terbaik',
                onTap: () {
                  Navigator.pop(context);
                  _bukaGoogleMaps();
                },
              ),

              const SizedBox(height: 4),

              // Gojek option
              _buildAppOption(
                logoWidget: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    'https://upload.wikimedia.org/wikipedia/commons/thumb/3/30/Gojek_logo_2019.svg/512px-Gojek_logo_2019.svg.png',
                    width: 42,
                    height: 42,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF00AA13),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.motorcycle, color: Colors.white, size: 22),
                    ),
                  ),
                ),
                label: 'Gojek',
                subtitle: 'Pesan GoRide / GoCar',
                onTap: () {
                  Navigator.pop(context);
                  _bukaGojek();
                },
              ),

              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAppOption({
    required Widget logoWidget,
    required String label,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            logoWidget,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600)),
                  Text(subtitle,
                      style: const TextStyle(
                          color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios,
                color: Colors.white38, size: 14),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final destination = LatLng(widget.lat, widget.lng);

    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: Stack(
        children: [
          // ── Full Screen Map ──────────────────────────────────────────
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: destination,
              initialZoom: 15,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.teknisiku',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: destination,
                    width: 44,
                    height: 44,
                    child: const Icon(
                      Icons.location_pin,
                      color: Colors.red,
                      size: 44,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // ── App Bar overlay ──────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFF020C1B).withOpacity(0.85),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_back_ios_new,
                          color: Colors.white, size: 15),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF020C1B).withOpacity(0.85),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.namaToko,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            widget.alamat,
                            style: const TextStyle(
                                color: Colors.white54, fontSize: 11),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Tombol center ke marker ──────────────────────────────────
          Positioned(
            right: 16,
            bottom: 120,
            child: GestureDetector(
              onTap: () => _mapController.move(destination, 15),
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E6AFB),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(Icons.my_location,
                    color: Colors.white, size: 22),
              ),
            ),
          ),

          // ── Bottom Buttons ───────────────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              decoration: BoxDecoration(
                color: const Color(0xFF020C1B).withOpacity(0.92),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  // Tombol Google Maps
                  Expanded(
                    child: GestureDetector(
                      onTap: _bukaGoogleMaps,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E6AFB),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.directions,
                                color: Colors.white, size: 18),
                            SizedBox(width: 8),
                            Text(
                              'Google Maps',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Tombol Peta Lainnya
                  Expanded(
                    child: GestureDetector(
                      onTap: _bukaBottomSheetPilihan,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF8C00),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.map_outlined,
                                color: Colors.white, size: 18),
                            SizedBox(width: 8),
                            Text(
                              'Peta Lainnya',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}