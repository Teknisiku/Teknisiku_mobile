import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:teknisiku/service/detail_invoice_service.dart';
import 'package:teknisiku/pages/user/teknisi_profile_page.dart';
import 'package:teknisiku/pages/user/cabang_detail.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

// ── Helper class koordinat
class _LatLng {
  final double lat;
  final double lng;
  const _LatLng(this.lat, this.lng);
}

// ── Parse "lat, lng" dari kolom koordinat_gps Supabase
_LatLng? _parseKoordinatGps(String? raw) {
  if (raw == null || !raw.contains(',')) return null;
  final parts = raw.split(',');
  if (parts.length < 2) return null;
  final lat = double.tryParse(parts[0].trim());
  final lng = double.tryParse(parts[1].trim());
  if (lat == null || lng == null) return null;
  return _LatLng(lat, lng);
}

// ═════════════════════════════════════════════════════════════════════════════
// CABANG MAP PAGE — halaman full map (Gambar 2)
// ═════════════════════════════════════════════════════════════════════════════
class CabangMapPage extends StatefulWidget {
  final double destLat;
  final double destLng;
  final String namaCabang;

  const CabangMapPage({
    super.key,
    required this.destLat,
    required this.destLng,
    required this.namaCabang,
  });

  @override
  State<CabangMapPage> createState() => _CabangMapPageState();
}

class _CabangMapPageState extends State<CabangMapPage> {
  LatLng? _userLocation;
  List<LatLng> _routePoints = [];
  bool _loadingRoute = false;
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _getUserLocation();
  }

  Future<void> _getUserLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) return;

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      if (mounted) {
        setState(() {
          _userLocation = LatLng(position.latitude, position.longitude);
        });
      }
    } catch (e) {
      debugPrint('Gagal ambil lokasi: $e');
    }
  }

  Future<void> _fetchRoute() async {
    if (_userLocation == null || _loadingRoute) return;

    setState(() => _loadingRoute = true);

    try {
      final url =
          'https://router.project-osrm.org/route/v1/driving/'
          '${_userLocation!.longitude},${_userLocation!.latitude};'
          '${widget.destLng},${widget.destLat}'
          '?overview=full&geometries=geojson';

      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final coords =
            data['routes']?[0]?['geometry']?['coordinates'] as List?;

        if (coords != null) {
          final points = coords
              .map((c) =>
                  LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
              .toList();
          if (mounted) setState(() => _routePoints = points);

          // Fit bounds ke seluruh rute
          if (_userLocation != null && mounted) {
            final bounds = LatLngBounds.fromPoints(
                [_userLocation!, LatLng(widget.destLat, widget.destLng), ...points]);
            _mapController.fitCamera(
              CameraFit.bounds(
                bounds: bounds,
                padding: const EdgeInsets.all(60),
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Gagal fetch rute: $e');
    } finally {
      if (mounted) setState(() => _loadingRoute = false);
    }
  }

  Future<void> _bukaGoogleMaps() async {
    final uri = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=${widget.destLat},${widget.destLng}&travelmode=driving');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _bukaPetaLain() async {
    final uri = Uri.parse(
        'geo:${widget.destLat},${widget.destLng}?q=${widget.destLat},${widget.destLng}(${widget.namaCabang})');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      final fallback = Uri.parse(
          'https://www.openstreetmap.org/?mlat=${widget.destLat}&mlon=${widget.destLng}#map=17/${widget.destLat}/${widget.destLng}');
      await launchUrl(fallback, mode: LaunchMode.externalApplication);
    }
  }

  void _centerToUser() {
    if (_userLocation != null) {
      _mapController.move(_userLocation!, 16);
    }
  }

  @override
  Widget build(BuildContext context) {
    final destination = LatLng(widget.destLat, widget.destLng);

    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        title: Text(widget.namaCabang),
        backgroundColor: const Color(0xFF020C1B),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          // ── Peta Full ─────────────────────────────────────────────────
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: destination,
              initialZoom: 15,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.teknisiku.app',
              ),
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      strokeWidth: 5.0,
                      color: const Color(0xFF1A73E8),
                    ),
                  ],
                ),
              if (_userLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _userLocation!,
                      width: 36,
                      height: 36,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A73E8),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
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

          // ── Tombol Tampilkan Rute (atas tengah) ───────────────────────
          Positioned(
            top: 16,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTap: _loadingRoute ? null : _fetchRoute,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF8C00),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: _loadingRoute
                      ? const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            ),
                            SizedBox(width: 8),
                            Text("Memuat rute...",
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14)),
                          ],
                        )
                      : const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.navigation,
                                color: Colors.white, size: 18),
                            SizedBox(width: 8),
                            Text("Tampilkan Rute",
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14)),
                          ],
                        ),
                ),
              ),
            ),
          ),

          // ── Tombol Lokasi User (kanan bawah, di atas tombol navigasi) ──
          Positioned(
            right: 16,
            bottom: 90,
            child: FloatingActionButton(
              onPressed: _centerToUser,
              backgroundColor: const Color(0xFF1A73E8),
              child: const Icon(Icons.my_location, color: Colors.white),
            ),
          ),

          // ── Tombol Google Maps & Peta Lainnya (bawah) ─────────────────
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: _bukaGoogleMaps,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A73E8),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.assistant_navigation,
                            color: Colors.white, size: 18),
                        SizedBox(width: 8),
                        Text("Google Maps",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: _bukaPetaLain,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF8C00),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.map_outlined,
                            color: Colors.white, size: 18),
                        SizedBox(width: 8),
                        Text("Peta Lainnya",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                      ],
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// INVOICE DETAIL PAGE
// ═════════════════════════════════════════════════════════════════════════════
class InvoiceDetailPage extends StatefulWidget {
  final String idTransaksi;
  const InvoiceDetailPage({super.key, required this.idTransaksi});

  @override
  State<InvoiceDetailPage> createState() => _InvoiceDetailPageState();
}

class _InvoiceDetailPageState extends State<InvoiceDetailPage> {

  static const List<Map<String, String>> _statusSteps = [
    {'key': 'menunggu',                  'label': 'Menunggu konfirmasi teknisi'},
    {'key': 'menunggu aproval pengguna', 'label': 'Menunggu persetujuan pengguna'},
    {'key': 'dalam antrian',             'label': 'Dalam antrian'},
    {'key': 'sedang dikerjakan',         'label': 'Sedang dikerjakan teknisi'},
    {'key': 'menunggu pembayaran',       'label': 'Menunggu pembayaran'},
    {'key': 'pembayaran diverifikasi',   'label': 'Pembayaran diverifikasi'},
    {'key': 'selesai',                   'label': 'Selesai'},
  ];

  bool _isUpdating = false;

  // ── Update status transaksi ke Supabase
  Future<void> _updateStatus(String statusBaru) async {
    if (_isUpdating) return;
    setState(() => _isUpdating = true);
    try {
      await Supabase.instance.client
          .from('transaksi')
          .update({'status_servis': statusBaru})
          .eq('id_transaksi', widget.idTransaksi);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              statusBaru == 'dibatalkan'
                  ? 'Pesanan berhasil dibatalkan'
                  : 'Penawaran berhasil disetujui',
            ),
            backgroundColor:
                statusBaru == 'dibatalkan' ? Colors.red : Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal update status: \$e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  // ── Dialog konfirmasi sebelum aksi
  Future<void> _showConfirmDialog({
    required String title,
    required String message,
    required String statusBaru,
    required Color confirmColor,
    required String confirmLabel,
  }) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF101D35),
        title: Text(title,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(message,
            style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal',
                style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: confirmColor),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (confirm == true) await _updateStatus(statusBaru);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        title: const Text("Detail Invoice"),
        backgroundColor: const Color(0xFF020C1B),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: DetailInvoiceService().getDetailInvoice(widget.idTransaksi),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data;
          if (data == null) {
            return const Center(
              child: Text("Data tidak ditemukan",
                  style: TextStyle(color: Colors.white)),
            );
          }

          final String statusServis =
              (data['status_servis'] ?? '').toString().toLowerCase().trim();
          final List detailList = data['detail_list'] ?? [];

          // ── Parse koordinat_gps dari cabang
          final _LatLng? cabangLatLng = _parseKoordinatGps(
            data['cabang']?['koordinat_gps']?.toString(),
          );
          final double? lat = cabangLatLng?.lat;
          final double? lng = cabangLatLng?.lng;
          final String namaCabang =
              data['cabang']?['nama_cabang'] ?? 'Lokasi Cabang';
          final String alamatCabang =
              data['cabang']?['alamat_lengkap'] ?? '-';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── 1. TEKNISI ────────────────────────────────────────────
                _buildSectionTitle("Teknisi yang mengerjakan"),
                _buildCard([
                  if (data['teknisi'] != null)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      onTap: () {
                        final idTeknisi =
                            data['teknisi']?['id_teknisi'] ??
                            data['teknisi']?['id'] ??
                            data['teknisi']?['id_user'] ??
                            data['id_teknisi'];
                        if (idTeknisi != null &&
                            idTeknisi.toString().trim().toLowerCase() != 'null' &&
                            idTeknisi.toString().trim().isNotEmpty) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TeknisiProfilePage(
                                  idTeknisi: idTeknisi.toString()),
                            ),
                          );
                        }
                      },
                      leading: CircleAvatar(
                        backgroundImage: NetworkImage(
                          data['teknisi']?['pengguna']?['gambar_profile'] ?? '',
                        ),
                        onBackgroundImageError: (_, __) {},
                        child: data['teknisi']?['pengguna']?['gambar_profile'] ==
                                null
                            ? const Icon(Icons.person, color: Colors.white)
                            : null,
                      ),
                      title: Text(
                        data['teknisi']?['pengguna']?['nama'] ?? 'Teknisi',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        data['teknisi']?['cabang']?['nama_cabang'] ?? '-',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      trailing: GestureDetector(
                        onTap: () async {
                          // Ambil data teknisi
                          dynamic teknisiData = data['teknisi'];
                          String? phone;
                          
                          if (teknisiData != null) {
                            dynamic penggunaData = teknisiData['pengguna'];
                            if (penggunaData is List && penggunaData.isNotEmpty) {
                              phone = penggunaData[0]['no_telp']?.toString();
                            } else if (penggunaData is Map) {
                              phone = penggunaData['no_telp']?.toString();
                            }
                            
                            // Cadangan jika no_telp kosong
                            phone ??= teknisiData['cabang']?['no_telp_cabang']?.toString();
                          }

                          if (phone == null || phone.isEmpty) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Nomor telepon teknisi tidak tersedia")),
                              );
                            }
                            return;
                          }

                          String formattedPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
                          if (formattedPhone.startsWith('0')) {
                            formattedPhone = '62${formattedPhone.substring(1)}';
                          }
                          
                          final url = "https://wa.me/$formattedPhone";
                          final uri = Uri.parse(url);
                          
                          try {
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(uri, mode: LaunchMode.externalApplication);
                            } else {
                              await launchUrl(uri, mode: LaunchMode.externalApplication);
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Gagal membuka WhatsApp: $e")),
                              );
                            }
                          }
                        },
                        behavior: HitTestBehavior.opaque,
                        child: const Padding(
                          padding: EdgeInsets.all(8.0),
                          child: Icon(Icons.chat, color: Colors.green),
                        ),
                      ),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: [
                          Icon(Icons.hourglass_empty,
                              color: Colors.orange, size: 30),
                          SizedBox(height: 7),
                          Text("Menunggu Teknisi",
                              style: TextStyle(
                                  color: Colors.white70,
                                  fontWeight: FontWeight.bold)),
                          SizedBox(height: 4),
                          Text(
                            "Pesanan Anda sedang menunggu persetujuan teknisi",
                            textAlign: TextAlign.center,
                            style:
                                TextStyle(color: Colors.white38, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                ]),

                // ── 2. QR CODE ────────────────────────────────────────────
                const SizedBox(height: 20),
                Center(
                  child: Column(children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      color: Colors.white,
                      child: QrImageView(data: widget.idTransaksi, size: 180),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      "Kode Invoice : ${widget.idTransaksi.length >= 8 ? widget.idTransaksi.substring(0, 8).toUpperCase() : widget.idTransaksi.toUpperCase()}",
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 15),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF101D35),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.orange),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Tolong berikan kode ini kepada teknisi ketika menyerahkan dan mengambil komponen",
                            style:
                                TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ),
                      ]),
                    ),
                  ]),
                ),

                // ── 3. STATUS PESANAN ─────────────────────────────────────
                _buildSectionTitle("Status Pesanan"),
                _buildCard([
                  if (statusServis == 'dibatalkan')
                    _buildStatusItem("Pesanan dibatalkan", true, isError: true)
                  else
                    ..._buildStatusStepWidgets(statusServis),
                ]),

                // ── 4. PERANGKAT ──────────────────────────────────────────
                _buildSectionTitle("Perangkat yang digunakan"),
                _buildCard([
                  Row(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: data['perangkat']?['foto_perangkat'] != null
                          ? Image.network(
                              data['perangkat']['foto_perangkat'],
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                  Icons.devices,
                                  color: Colors.white54,
                                  size: 60),
                            )
                          : const Icon(Icons.devices,
                              color: Colors.white54, size: 60),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildDeviceStatusBadge(data['perangkat']?['status'] ?? 'normal'),
                            const SizedBox(height: 8),
                            Text(
                              data['perangkat']?['nama'] ?? '-',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                            Text(
                              "${data['perangkat']?['merk'] ?? ''} ${data['perangkat']?['model'] ?? ''}"
                                  .trim(),
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ]),
                    ),
                  ]),
                ]),

                // ── 5. MENU ANTRIAN ───────────────────────────────────────
                _buildSectionTitle("Menu Antrian"),
                Row(children: [
                  Expanded(
                    child: _buildAntrianCard(
                      "Regular", 
                      _formatRupiah(data['antrian_settings']?['harga_regular'] ?? 0), 
                      data['antrian_settings']?['estimasi_regular'] ?? "1 - 2 Hari",
                      data['tipe_antrian']?.toString().toLowerCase() == 'regular',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildAntrianCard(
                      "Express", 
                      _formatRupiah(data['antrian_settings']?['harga_express'] ?? 25000), 
                      data['antrian_settings']?['estimasi_express'] ?? "< 1 Hari",
                      data['tipe_antrian']?.toString().toLowerCase() == 'express',
                    ),
                  ),
                ]),

                // ── 6. RINCIAN JASA ───────────────────────────────────────
                _buildSectionTitle("Rincian Jasa"),
                _buildCard([
                  // BIAYA ANTRIAN (REGULAR/EXPRESS)
                  if (data['tipe_antrian'] != null) ...[
                    _buildRincianRow(
                      "Biaya Antrian (${data['tipe_antrian'].toString().toUpperCase()})", 
                      "Rp ${_formatRupiah(data['tipe_antrian'].toString().toLowerCase() == 'express' 
                        ? (data['antrian_settings']?['harga_express'] ?? 25000) 
                        : (data['antrian_settings']?['harga_regular'] ?? 0))}"
                    ),
                    const Divider(color: Colors.white10, height: 16),
                  ],

                  if (detailList.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        "Belum ada rincian jasa / produk",
                        style: TextStyle(color: Colors.white54, fontSize: 13),
                      ),
                    )
                  else
                    ...detailList.map((item) {
                      final String nama =
                          item['nama']?.toString() ?? 'Layanan';
                      final String tipe = item['tipe']?.toString() ?? '';
                      final String harga = _formatRupiah(item['harga']);
                      final String label =
                          tipe == 'produk' ? "$nama (produk)" : nama;
                      return _buildRincianRow(label, "Rp $harga");
                    }),
                  const Divider(color: Colors.white24, height: 24),
                  
                  // HITUNG TOTAL AKHIR (Termasuk Biaya Antrian)
                  _buildTotalRow(data, detailList),
                ]),

                // ── 7. CABANG TOKO ────────────────────────────────────────
                _buildSectionTitle("Tujuan Cabang"),
                GestureDetector(
                  onTap: () {
                    final idCabang = data['id_cabang']?.toString();
                    if (idCabang != null && idCabang.isNotEmpty) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              CabangDetailPage(idCabang: idCabang),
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
                    child: Row(children: [
                      const Icon(Icons.home_work_outlined,
                          color: Colors.white, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Lokasi Servis',
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 11)),
                              Text(
                                namaCabang,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14),
                              ),
                            ]),
                      ),
                      const Icon(Icons.arrow_forward_ios,
                          color: Colors.white, size: 14),
                    ]),
                  ),
                ),

                // ── 8. ALAMAT TOKO + PETA ─────────────────────────────────
                _buildSectionTitle("Alamat toko"),
                _buildCard([
                  if (lat != null && lng != null) ...[
                    // ── Static map preview — klik buka CabangMapPage ──────
                    _buildStaticMapPreview(context, lat, lng, namaCabang),
                    const SizedBox(height: 12),
                  ] else ...[
                    Container(
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade800,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text("Koordinat lokasi belum tersedia",
                            style: TextStyle(color: Colors.white54)),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(children: [
                    const Icon(Icons.location_on,
                        color: Color(0xFFFF8C00), size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(alamatCabang,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13)),
                    ),
                  ]),
                ]),

                // ── 9. FOTO KERUSAKAN ─────────────────────────────────────
                if (data['gambar_konsultasi'] != null &&
                    (data['gambar_konsultasi'] as List).isNotEmpty) ...[
                  _buildSectionTitle("Foto Kerusakan"),
                  SizedBox(
                    height: 150,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount:
                          (data['gambar_konsultasi'] as List).length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final img = data['gambar_konsultasi'][index];
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            img['url_gambar'] ?? '',
                            width: 200,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 200,
                              color: Colors.white10,
                              child: const Icon(Icons.broken_image,
                                  color: Colors.white24),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // ── 10. DESKRIPSI KONSULTASI ──────────────────────────────
                _buildSectionTitle("Deskripsi Konsultasi"),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF101D35),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Text(
                    (data['deskripsi_konsultasi'] != null &&
                            data['deskripsi_konsultasi']
                                .toString()
                                .isNotEmpty)
                        ? data['deskripsi_konsultasi']
                        : "Tidak ada deskripsi konsultasi",
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 14),
                  ),
                ),

                // ── 11. TOMBOL AKSI ───────────────────────────────────────
                const SizedBox(height: 30),
                _buildActionButtons(context, statusServis),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // STATIC MAP PREVIEW — non-interaktif, klik buka CabangMapPage
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildStaticMapPreview(
      BuildContext context, double lat, double lng, String namaCabang) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CabangMapPage(
            destLat: lat,
            destLng: lng,
            namaCabang: namaCabang,
          ),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 220,
          child: AbsorbPointer(
            // AbsorbPointer: peta tidak dapat di-scroll/zoom, hanya bisa di-tap
            child: FlutterMap(
              options: MapOptions(
                initialCenter: LatLng(lat, lng),
                initialZoom: 15,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.teknisiku.app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(lat, lng),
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
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // TOMBOL AKSI KONDISIONAL
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildActionButtons(BuildContext context, String statusServis) {
    final bool bisaBatalkan = statusServis == 'menunggu' ||
        statusServis == 'menunggu aproval pengguna';
    final bool bisaSetujui = statusServis == 'menunggu aproval pengguna';

    if (!bisaBatalkan) return const SizedBox.shrink();

    return Column(children: [
      if (bisaSetujui) ...[
        SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1A8C4E),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: _isUpdating
                ? null
                : () => _showConfirmDialog(
                      title: 'Setujui Penawaran',
                      message:
                          'Apakah Anda yakin ingin menyetujui penawaran ini? Pesanan akan masuk ke antrian.',
                      statusBaru: 'dalam antrian',
                      confirmColor: const Color(0xFF1A8C4E),
                      confirmLabel: 'Setujui',
                    ),
            icon: const Icon(Icons.check_circle_outline, color: Colors.white),
            label: const Text("Setujui Penawaran",
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(height: 10),
      ],
      SizedBox(
        width: double.infinity,
        height: 55,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFE53935),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: _isUpdating
              ? null
              : () => _showConfirmDialog(
                    title: 'Batalkan Pesanan',
                    message:
                        'Apakah Anda yakin ingin membatalkan pesanan ini? Tindakan ini tidak dapat dibatalkan.',
                    statusBaru: 'dibatalkan',
                    confirmColor: const Color(0xFFE53935),
                    confirmLabel: 'Ya, Batalkan',
                  ),
          icon: const Icon(Icons.cancel_outlined, color: Colors.white),
          label: const Text("Batalkan Pesanan",
              style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    ]);
  }

  // ═════════════════════════════════════════════════════════════════════════
  // STATUS STEP BUILDER
  // ═════════════════════════════════════════════════════════════════════════
  List<Widget> _buildStatusStepWidgets(String statusServis) {
    final int currentIdx =
        _statusSteps.indexWhere((s) => s['key'] == statusServis);
    return _statusSteps.asMap().entries.map((entry) {
      final int idx = entry.key;
      final Map<String, String> step = entry.value;
      final bool isActive = currentIdx >= 0 && idx <= currentIdx;
      final bool isCurrent = step['key'] == statusServis;
      return _buildStatusItem(step['label']!, isActive, isCurrent: isCurrent);
    }).toList();
  }

  // ═════════════════════════════════════════════════════════════════════════
  // HELPER WIDGETS
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildSectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Text(title,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14)),
      );

  Widget _buildCard(List<Widget> children) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xFF101D35),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children),
      );

  Widget _buildStatusItem(String text, bool active,
      {bool isCurrent = false, bool isError = false}) {
    final Color color =
        isError ? Colors.red : (active ? Colors.blue : Colors.grey.shade600);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Icon(
          isError
              ? Icons.cancel
              : (active
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked),
          color: color,
          size: 18,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color:
                  isError ? Colors.red : (active ? Colors.white : Colors.grey),
              fontWeight:
                  isCurrent ? FontWeight.bold : FontWeight.normal,
              fontSize: 13,
            ),
          ),
        ),
        if (isCurrent && !isError)
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.15),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.blue.withOpacity(0.4)),
            ),
            child: const Text("Saat ini",
                style: TextStyle(color: Colors.blue, fontSize: 10)),
          ),
      ]),
    );
  }

  Widget _buildAntrianCard(
          String title, String price, String time, bool active) {
    final String priceDisplay = (price == '0') ? "Gratis" : "Rp $price";
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: active
            ? const Color(0xFF101D35)
            : const Color(0xFF1A1A2E),
        border: active
            ? Border.all(color: Colors.blue, width: 1.5)
            : null,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(children: [
        Text(title,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(priceDisplay,
            style:
                const TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 5),
        const Text("Estimasi",
            style: TextStyle(color: Colors.grey, fontSize: 10)),
        Text(time,
            style:
                const TextStyle(color: Colors.white, fontSize: 13)),
      ]),
    );
  }

  Widget _buildTotalRow(Map<String, dynamic> data, List detailList) {
    double totalDetail = 0;
    for (var item in detailList) {
      totalDetail += (item['harga'] as num?)?.toDouble() ?? 0;
    }

    double feeAntrian = 0;
    final String tipe = data['tipe_antrian']?.toString().toLowerCase() ?? 'regular';
    if (tipe == 'express') {
      feeAntrian = (data['antrian_settings']?['harga_express'] as num?)?.toDouble() ?? 25000;
    } else {
      feeAntrian = (data['antrian_settings']?['harga_regular'] as num?)?.toDouble() ?? 0;
    }

    final double totalAkhir = totalDetail + feeAntrian;

    return _buildRincianRow(
      "Total Biaya",
      "Rp ${_formatRupiah(totalAkhir)}",
      isBold: true,
    );
  }

  Widget _buildRincianRow(String title, String val,
          {bool isBold = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 13))),
              const SizedBox(width: 12),
              Text(
                val,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight:
                      isBold ? FontWeight.bold : FontWeight.normal,
                  fontSize: isBold ? 15 : 13,
                ),
              ),
            ]),
      );

  String _formatRupiah(dynamic value) {
    if (value == null) return '0';
    final num? parsed = num.tryParse(value.toString());
    if (parsed == null) return '0';
    final int intVal = parsed.toInt();
    final String str = intVal.toString();
    final StringBuffer result = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      if (count > 0 && count % 3 == 0) result.write('.');
      result.write(str[i]);
      count++;
    }
    return result.toString().split('').reversed.join();
  }

  Widget _buildDeviceStatusBadge(String status) {
    Color backgroundColor;
    Color textColor;
    String label;

    switch (status.toLowerCase()) {
      case "normal":
        backgroundColor = Colors.green.withOpacity(0.15);
        textColor = Colors.green;
        label = "Normal";
        break;
      case "menunggu":
      case "dalam antrian":
      case "dikerjakan":
        backgroundColor = const Color(0xFFFF8C00).withOpacity(0.15);
        textColor = const Color(0xFFFF8C00);
        label = "Sedang Diperbaiki";
        break;
      case "selesai":
        backgroundColor = const Color(0xFF1E6AFB).withOpacity(0.15);
        textColor = const Color(0xFF1E6AFB);
        label = "Selesai Servis";
        break;
      case "dibatalkan":
        backgroundColor = Colors.red.withOpacity(0.15);
        textColor = Colors.red;
        label = "Dibatalkan";
        break;
      default:
        backgroundColor = Colors.grey.withOpacity(0.15);
        textColor = Colors.grey;
        label = status.toUpperCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}