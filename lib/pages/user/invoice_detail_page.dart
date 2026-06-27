import 'dart:async';
import 'dart:convert';
import 'dart:io' show File;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image/image.dart' as img;
import 'package:teknisiku/service/detail_invoice_service.dart';
import 'package:teknisiku/service/teknisi_transaksi_service.dart';
import 'package:teknisiku/pages/user/teknisi_profile_page.dart';
import 'package:teknisiku/pages/user/cabang_detail.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:teknisiku/service/auth_service.dart';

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
        final coords = data['routes']?[0]?['geometry']?['coordinates'] as List?;

        if (coords != null) {
          final points = coords
              .map(
                (c) =>
                    LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
              )
              .toList();
          if (mounted) setState(() => _routePoints = points);

          // Fit bounds ke seluruh rute
          if (_userLocation != null && mounted) {
            final bounds = LatLngBounds.fromPoints([
              _userLocation!,
              LatLng(widget.destLat, widget.destLng),
              ...points,
            ]);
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
      'https://www.google.com/maps/dir/?api=1&destination=${widget.destLat},${widget.destLng}&travelmode=driving',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _bukaPetaLain() async {
    final uri = Uri.parse(
      'geo:${widget.destLat},${widget.destLng}?q=${widget.destLat},${widget.destLng}(${widget.namaCabang})',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      final fallback = Uri.parse(
        'https://www.openstreetmap.org/?mlat=${widget.destLat}&mlon=${widget.destLng}#map=17/${widget.destLat}/${widget.destLng}',
      );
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
            options: MapOptions(initialCenter: destination, initialZoom: 15),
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
                    horizontal: 20,
                    vertical: 12,
                  ),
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
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 8),
                            Text(
                              "Memuat rute...",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        )
                      : const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.navigation,
                              color: Colors.white,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              "Tampilkan Rute",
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
            child: Row(
              children: [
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
                          Icon(
                            Icons.assistant_navigation,
                            color: Colors.white,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text(
                            "Google Maps",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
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
                          Icon(
                            Icons.map_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text(
                            "Peta Lainnya",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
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
  Map<String, dynamic>? _transaksiData;
  bool _isLoading = true;
  StreamSubscription<List<Map<String, dynamic>>>? _transaksiSub;
  StreamSubscription<List<Map<String, dynamic>>>? _layananSub;
  StreamSubscription<List<Map<String, dynamic>>>? _produkSub;
  StreamSubscription<List<Map<String, dynamic>>>? _notifSub;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _refreshDetail();
    _setupRealtime();
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted && !_isUpdating && !_isProcessingPayment) {
        _refreshDetail(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _transaksiSub?.cancel();
    _layananSub?.cancel();
    _produkSub?.cancel();
    _notifSub?.cancel();
    _pollingTimer?.cancel();
    super.dispose();
  }

  void _setupRealtime() {
    // Fungsi bantuan untuk refresh & memunculkan snackbar (debounce sederhana bisa ditambahkan jika perlu)
    void onRealtimeUpdate(String source) {
      if (mounted) {
        _refreshDetail();
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Memperbarui data pesanan...'),
            backgroundColor: const Color(0xFFFF8C00),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }

    try {
      _transaksiSub = Supabase.instance.client
          .from('transaksi')
          .stream(primaryKey: ['id_transaksi'])
          .eq('id_transaksi', widget.idTransaksi)
          .listen((_) => onRealtimeUpdate('transaksi'));
    } catch (e) {
      debugPrint('Realtime stream transaksi tidak tersedia: $e');
    }

    try {
      _layananSub = Supabase.instance.client
          .from('layanan_servis')
          .stream(primaryKey: ['id'])
          .eq('id_transaksi', widget.idTransaksi)
          .listen((_) => onRealtimeUpdate('layanan'));
    } catch (e) {
      debugPrint('Realtime stream layanan_servis tidak tersedia: $e');
    }

    try {
      _produkSub = Supabase.instance.client
          .from('detail_transaksi')
          .stream(primaryKey: ['id'])
          .eq('id_transaksi', widget.idTransaksi)
          .listen((_) => onRealtimeUpdate('produk'));
    } catch (e) {
      debugPrint('Realtime stream detail_transaksi tidak tersedia: $e');
    }

    // Mendengarkan juga dari tabel notifikasi sebagai trigger backup realtime
    try {
      final userId = AuthService.currentUserProfile?['id_user']?.toString();
      if (userId != null) {
        _notifSub = Supabase.instance.client
            .from('notifikasi')
            .stream(primaryKey: ['id'])
            .eq('id_user', userId)
            .listen((_) => onRealtimeUpdate('notifikasi'));
      }
    } catch (e) {
      debugPrint('Realtime stream notifikasi tidak tersedia: $e');
    }
  }

  Future<void> _refreshDetail({bool silent = false}) async {
    if (!silent && _transaksiData == null) {
      if (mounted) setState(() => _isLoading = true);
    }
    final data = await DetailInvoiceService().getDetailInvoice(
      widget.idTransaksi,
    );
    if (mounted) {
      setState(() {
        _transaksiData = data;
        _isLoading = false;
      });
    }
  }

  static const List<Map<String, String>> _statusSteps = [
    {'key': 'menunggu', 'label': 'Menunggu konfirmasi teknisi'},
    {'key': 'menunggu verifikasi', 'label': 'Menunggu persetujuan pengguna'},
    {'key': 'dalam antrian', 'label': 'Dalam antrian'},
    {'key': 'dikerjakan', 'label': 'Sedang dikerjakan teknisi'},
    {'key': 'menunggu pembayaran', 'label': 'Menunggu pembayaran'},
    {'key': 'selesai', 'label': 'Selesai'},
  ];

  static const Map<String, String> _statusDescriptions = {
    'menunggu': 'Pesanan Anda sedang menunggu konfirmasi dari teknisi',
    'menunggu verifikasi':
        'Teknisi telah mengajukan penawaran biaya. Silakan periksa dan setujui untuk melanjutkan.',
    'dalam antrian': 'Pesanan Anda telah masuk dalam antrian pengerjaan',
    'dikerjakan': 'Teknisi sedang mengerjakan perangkat Anda',
    'verifikasi_perubahan':
        'Teknisi mengajukan perubahan biaya. Silakan periksa dan setujui.',
    'menunggu pembayaran':
        'Pengerjaan selesai! Silakan lakukan pembayaran untuk menyelesaikan pesanan.',
    'selesai':
        'Pesanan telah selesai. Terima kasih telah menggunakan jasa kami.',
    'dibatalkan': 'Pesanan telah dibatalkan',
  };

  String _getStatusDescription(String status) {
    return _statusDescriptions[status] ?? 'Status tidak dikenal';
  }

  bool _isUpdating = false;
  bool _isProcessingPayment = false;

  // ── Update status transaksi ke Supabase
  Future<void> _updateStatus(String statusBaru) async {
    if (_isUpdating) return;
    setState(() => _isUpdating = true);

    try {
      final token = AuthService.accessToken?.replaceAll('"', '').trim();
      if (token == null) throw Exception('Token tidak ditemukan');

      final uri = Uri.parse(
        '${dotenv.env['GATEWAY_URL']}/transaksi/${widget.idTransaksi}',
      );
      final resp = await http
          .patch(
            uri,
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: json.encode({'status_servis': statusBaru}),
          )
          .timeout(const Duration(seconds: 10));

      if (resp.statusCode != 200) {
        final err = resp.body.isNotEmpty
            ? resp.body
            : 'HTTP ${resp.statusCode}';
        throw Exception('Gagal mengupdate transaksi: $err');
      }

      if (mounted) {
        String pesan = 'Status berhasil diperbarui';
        Color warna = Colors.green;
        
        if (statusBaru == 'dibatalkan') {
          pesan = 'Pesanan berhasil dibatalkan';
          warna = Colors.red;
        } else if (statusBaru == 'dikerjakan') {
          pesan = 'Perubahan biaya ditolak';
          warna = const Color(0xFFE53935);
        } else if (statusBaru == 'dalam antrian') {
          pesan = 'Penawaran berhasil disetujui';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(pesan),
            backgroundColor: warna,
          ),
        );
        
        if (statusBaru == 'dibatalkan') {
          Navigator.pop(context, true);
        } else {
          _refreshDetail();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal update status: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  // ── Update tipe antrian (Regular / Express) via API gateway
  Future<void> _updateTipeAntrian(String tipeBaru) async {
    if (_isUpdating) return;
    setState(() => _isUpdating = true);

    try {
      final token = AuthService.accessToken?.replaceAll('"', '').trim();
      if (token == null) throw Exception('Token tidak ditemukan');

      final uri = Uri.parse(
        '${dotenv.env['GATEWAY_URL']}/transaksi/${widget.idTransaksi}',
      );
      final resp = await http
          .patch(
            uri,
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: json.encode({'tipe_antrian': tipeBaru}),
          )
          .timeout(const Duration(seconds: 10));

      if (resp.statusCode != 200) {
        final err = resp.body.isNotEmpty
            ? resp.body
            : 'HTTP ${resp.statusCode}';
        throw Exception('Gagal mengubah tipe antrian: $err');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Antrian diubah ke ${tipeBaru == 'express' ? 'Express' : 'Regular'}',
            ),
            backgroundColor: const Color(0xFF1E6AFB),
          ),
        );
      }
      _refreshDetail();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengubah tipe antrian: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  // ── Aksi setujui penawaran via API gateway (untuk status menunggu verifikasi)
  Future<void> _setujuiPenawaranVerifikasi() async {
    if (_isUpdating) return;
    setState(() => _isUpdating = true);
    try {
      final success = await TeknisiTransaksiService().lanjutkanStep(
        widget.idTransaksi,
      );
      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Penawaran berhasil disetujui'),
              backgroundColor: Colors.green,
            ),
          );
          _refreshDetail();
        }
      } else {
        throw Exception("Gagal menghubungi server");
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyetujui penawaran: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  // ── Tampilkan metode pembayaran untuk pengguna (saat menunggu pembayaran) ──
  Future<void> _showUserPaymentMethods(Map<String, dynamic> data) async {
    final String? idToko = data['cabang']?['id_toko']?.toString();
    if (idToko == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("ID Toko tidak ditemukan")));
      return;
    }

    setState(() => _isProcessingPayment = true);
    final methods = await TeknisiTransaksiService().getPaymentMethods(idToko);
    setState(() => _isProcessingPayment = false);

    if (!mounted) return;

    if (methods.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tidak ada metode pembayaran tersedia")),
      );
      return;
    }

    final selected = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      backgroundColor: const Color(0xFF0A192F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Pilih Metode Pembayaran",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Pilih metode pembayaran yang tersedia",
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 20),
                ...methods.map((m) {
                  IconData icon = Icons.payments_rounded;
                  String label =
                      "${m['jenis_pembayaran']} (${m['nama_penyedia']})";
                  if (m['jenis_pembayaran'] == 'QRIS')
                    icon = Icons.qr_code_scanner_rounded;
                  if (m['jenis_pembayaran'] == 'VA')
                    icon = Icons.account_balance_rounded;

                  return ListTile(
                    leading: Icon(icon, color: const Color(0xFFFF8C00)),
                    title: Text(
                      label,
                      style: const TextStyle(color: Colors.white),
                    ),
                    subtitle: Text(
                      m['jenis_pembayaran'] == 'Cash'
                          ? "Bayar langsung di toko"
                          : "Pembayaran online",
                      style: const TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                    onTap: () => Navigator.pop(context, m),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  );
                }),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );

    if (selected == null || !mounted) return;

    final String jenis = selected['jenis_pembayaran']?.toString() ?? '';
    final String penyedia = selected['nama_penyedia']?.toString() ?? '';

    // Update metode_bayar di database menggunakan API Gateway
    try {
      final token = AuthService.accessToken?.replaceAll('"', '').trim();
      if (token == null) throw Exception('Token tidak ditemukan');

      final uri = Uri.parse('${dotenv.env['GATEWAY_URL']}/transaksi/${widget.idTransaksi}');
      final resp = await http.patch(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({'metode_bayar': '$jenis - $penyedia'}),
      ).timeout(const Duration(seconds: 10));

      if (resp.statusCode != 200) {
        throw Exception("Server mengembalikan status ${resp.statusCode}: ${resp.body}");
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Gagal menyimpan metode pembayaran: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    if (jenis == 'Cash' || penyedia == 'Cash') {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Silakan bayar tunai di toko. Teknisi akan mengonfirmasi pembayaran.",
          ),
          backgroundColor: Color(0xFFFF8C00),
        ),
      );
      _refreshDetail();
    } else {
      // Online payment (Midtrans, etc.)
      await _processUserMidtransPayment(data);
    }
  }

  // ── Proses pembayaran Midtrans oleh pengguna ──
  Future<void> _processUserMidtransPayment(Map<String, dynamic> data) async {
    setState(() => _isProcessingPayment = true);

    double total = (data['total_bayar'] as num?)?.toDouble() ?? 0;

    final result = await TeknisiTransaksiService().createMidtransTransaction(
      idTransaksi: widget.idTransaksi,
      amount: total,
      customerDetails: {
        'first_name': data['pengguna']?['nama'] ?? 'Pelanggan',
        'phone': data['pengguna']?['no_telp'] ?? '',
      },
      itemDetails: [
        {
          'id': 'biaya_service',
          'price': total,
          'quantity': 1,
          'name': 'Biaya Servis',
        },
      ],
    );

    setState(() => _isProcessingPayment = false);

    if (result != null && result['redirect_url'] != null) {
      final url = Uri.parse(result['redirect_url']);
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Tidak dapat membuka URL pembayaran")),
          );
        }
      }
      if (mounted) _refreshDetail();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Gagal membuat transaksi pembayaran")),
        );
      }
    }
  }

  // ── Dialog konfirmasi sebelum aksi
  Future<void> _showConfirmDialog({
    required String title,
    required String message,
    required String statusBaru,
    required Color confirmColor,
    required String confirmLabel,
    bool isVerifikasi = false,
  }) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(message, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: confirmColor),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              confirmLabel,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      if (isVerifikasi) {
        await _setujuiPenawaranVerifikasi();
      } else {
        await _updateStatus(statusBaru);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20, top: 8, bottom: 8),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white12),
              color: const Color(0xFF0A192F),
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 14),
              onPressed: () => Navigator.pop(context),
              padding: EdgeInsets.zero,
            ),
          ),
        ),
        title: const Text(
          "Detail Invoice",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: false,
      ),
      body: RefreshIndicator(
        color: const Color(0xFFFF8C00),
        backgroundColor: const Color(0xFF020C1B),
        onRefresh: () async {
          await _refreshDetail(silent: false);
        },
        child: _isLoading && _transaksiData == null
            ? const Center(child: CircularProgressIndicator())
            : Builder(
                builder: (context) {
                  final data = _transaksiData;
            if (data == null) {
              return const SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: 300,
                  child: Center(
                    child: Text(
                      "Data tidak ditemukan",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              );
            }

            final String statusServis = (data['status_servis'] ?? '')
                .toString()
                .toLowerCase()
                .trim();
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
              physics: const AlwaysScrollableScrollPhysics(),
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
                              idTeknisi.toString().trim().toLowerCase() !=
                                  'null' &&
                              idTeknisi.toString().trim().isNotEmpty) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => TeknisiProfilePage(
                                  idTeknisi: idTeknisi.toString(),
                                ),
                              ),
                            );
                          }
                        },
                        leading: CircleAvatar(
                          backgroundImage: NetworkImage(
                            data['teknisi']?['pengguna']?['gambar_profile'] ??
                                '',
                          ),
                          onBackgroundImageError: (_, __) {},
                          child:
                              data['teknisi']?['pengguna']?['gambar_profile'] ==
                                  null
                              ? const Icon(Icons.person, color: Colors.white)
                              : null,
                        ),
                        title: Text(
                          data['teknisi']?['pengguna']?['nama'] ?? 'Teknisi',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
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
                              if (penggunaData is List &&
                                  penggunaData.isNotEmpty) {
                                phone = penggunaData[0]['no_telp']?.toString();
                              } else if (penggunaData is Map) {
                                phone = penggunaData['no_telp']?.toString();
                              }

                              // Cadangan jika no_telp kosong
                              phone ??= teknisiData['cabang']?['no_telp_cabang']
                                  ?.toString();
                            }

                            if (phone == null || phone.isEmpty) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      "Nomor telepon teknisi tidak tersedia",
                                    ),
                                  ),
                                );
                              }
                              return;
                            }

                            String formattedPhone = phone.replaceAll(
                              RegExp(r'[^0-9]'),
                              '',
                            );
                            if (formattedPhone.startsWith('0')) {
                              formattedPhone =
                                  '62${formattedPhone.substring(1)}';
                            }

                            final url = "https://wa.me/$formattedPhone";
                            final uri = Uri.parse(url);

                            try {
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              } else {
                                await launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text("Gagal membuka WhatsApp: $e"),
                                  ),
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
                            Icon(
                              Icons.hourglass_empty,
                              color: Colors.orange,
                              size: 30,
                            ),
                            SizedBox(height: 7),
                            Text(
                              "Menunggu Teknisi",
                              style: TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              "Pesanan Anda sedang menunggu persetujuan teknisi",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white38,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ]),

                  // ── 2. QR CODE ────────────────────────────────────────────
                  const SizedBox(height: 20),
                  Center(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          color: Colors.white,
                          child: QrImageView(
                            data: widget.idTransaksi,
                            size: 180,
                          ),
                        ),
                        const SizedBox(height: 15),
                        Text(
                          "Kode Invoice : ${widget.idTransaksi.length >= 8 ? widget.idTransaksi.substring(0, 8).toUpperCase() : widget.idTransaksi.toUpperCase()}",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 15),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF101D35),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: Colors.orange,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  "Tolong berikan kode ini kepada teknisi ketika menyerahkan dan mengambil komponen",
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── 3. STATUS PESANAN ─────────────────────────────────────
                  _buildSectionTitle("Status Pesanan"),
                  _buildCard([
                    if (statusServis == 'dibatalkan')
                      _buildStatusItem(
                        "Pesanan dibatalkan",
                        true,
                        isError: true,
                      )
                    else if (statusServis == 'verifikasi_perubahan')
                      _buildStatusItem(
                        "Teknisi mengajukan perubahan biaya",
                        true,
                        isCurrent: true,
                      )
                    else
                      ..._buildStatusStepWidgets(statusServis),
                  ]),
                  if (statusServis == 'verifikasi_perubahan')
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF8C00).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: const Color(0xFFFF8C00).withOpacity(0.3),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: Color(0xFFFF8C00),
                            size: 18,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "Teknisi mengubah rincian biaya. Silakan periksa dan setujui atau tolak perubahan.",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // ── Deskripsi status ────────────────────────────────────────
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E6AFB).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF1E6AFB).withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: Color(0xFF1E6AFB),
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _getStatusDescription(statusServis),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── 4. PERANGKAT ──────────────────────────────────────────
                  _buildSectionTitle("Perangkat yang digunakan"),
                  _buildCard([
                    Row(
                      children: [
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
                                    size: 60,
                                  ),
                                )
                              : const Icon(
                                  Icons.devices,
                                  color: Colors.white54,
                                  size: 60,
                                ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDeviceStatusBadge(
                                data['perangkat']?['status'] ?? 'normal',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                data['perangkat']?['nama'] ?? '-',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                "${data['perangkat']?['merk'] ?? ''} ${data['perangkat']?['model'] ?? ''}"
                                    .trim(),
                                style: const TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ]),

                  // ── 5. MENU ANTRIAN ───────────────────────────────────────
                  _buildSectionTitle("Menu Antrian"),
                  if (statusServis == 'menunggu')
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        "Ketuk untuk memilih jenis antrian",
                        style: TextStyle(color: Colors.white38, fontSize: 11),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: _buildAntrianCard(
                          "Regular",
                          _formatRupiah(
                            data['antrian_settings']?['harga_regular'] ?? 0,
                          ),
                          data['antrian_settings']?['estimasi_regular'] ??
                              "1 - 2 Hari",
                          data['tipe_antrian']?.toString().toLowerCase() ==
                              'regular',
                          onTap: statusServis == 'menunggu'
                              ? () => _updateTipeAntrian('regular')
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildAntrianCard(
                          "Express",
                          _formatRupiah(
                            data['antrian_settings']?['harga_express'] ?? 25000,
                          ),
                          data['antrian_settings']?['estimasi_express'] ??
                              "< 1 Hari",
                          data['tipe_antrian']?.toString().toLowerCase() ==
                              'express',
                          onTap: statusServis == 'menunggu'
                              ? () => _updateTipeAntrian('express')
                              : null,
                        ),
                      ),
                    ],
                  ),

                  // ── 6. RINCIAN JASA ───────────────────────────────────────
                  _buildSectionTitle("Rincian Jasa"),
                  _buildCard([
                    // BIAYA ANTRIAN (REGULAR/EXPRESS)
                    if (data['tipe_antrian'] != null) ...[
                      _buildRincianRow(
                        "Biaya Antrian (${data['tipe_antrian'].toString().toUpperCase()})",
                        "Rp ${_formatRupiah(data['tipe_antrian'].toString().toLowerCase() == 'express' ? (data['antrian_settings']?['harga_express'] ?? 25000) : (data['antrian_settings']?['harga_regular'] ?? 0))}",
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
                        final bool? isVerify = item['is_verify'] != null ? item['is_verify'] as bool : null;
                        final String label = tipe == 'produk'
                            ? "$nama (produk)"
                            : nama;
                        return _buildRincianRow(label, "Rp $harga", isVerify: isVerify);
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
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF8C00),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.home_work_outlined,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Lokasi Servis',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                                Text(
                                  namaCabang,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios,
                            color: Colors.white,
                            size: 14,
                          ),
                        ],
                      ),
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
                          child: Text(
                            "Koordinat lokasi belum tersedia",
                            style: TextStyle(color: Colors.white54),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Color(0xFFFF8C00),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            alamatCabang,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ]),

                  // ── 9. FOTO KERUSAKAN ─────────────────────────────────────
                  if (data['gambar_konsultasi'] != null &&
                      (data['gambar_konsultasi'] as List).isNotEmpty) ...[
                    _buildSectionTitle("Foto Kerusakan"),
                    SizedBox(
                      height: 150,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: (data['gambar_konsultasi'] as List).length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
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
                                child: const Icon(
                                  Icons.broken_image,
                                  color: Colors.white24,
                                ),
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
                      color: const Color(0xFF0A192F),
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
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ),

                  // ── 11. ULASAN (hanya jika status selesai) ────────────────
                  if (statusServis == 'selesai') ...[
                    const SizedBox(height: 20),
                    _buildReviewSection(data),
                  ],

                  // ── 12. TOMBOL AKSI ───────────────────────────────────────
                  const SizedBox(height: 30),
                  _buildActionButtons(context, statusServis, data),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // STATIC MAP PREVIEW — non-interaktif, klik buka CabangMapPage
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildStaticMapPreview(
    BuildContext context,
    double lat,
    double lng,
    String namaCabang,
  ) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              CabangMapPage(destLat: lat, destLng: lng, namaCabang: namaCabang),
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
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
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
  Widget _buildActionButtons(
    BuildContext context,
    String statusServis,
    Map<String, dynamic> data,
  ) {
    final bool bisaBatalkan =
        statusServis == 'menunggu' ||
        statusServis == 'menunggu verifikasi' ||
        statusServis == 'menunggu aproval pengguna';
    final bool bisaSetujui =
        statusServis == 'menunggu verifikasi' ||
        statusServis == 'menunggu aproval pengguna';

    // ── KHUSUS: Menunggu Pembayaran (Pengguna memilih metode & bayar) ──
    if (statusServis == 'menunggu pembayaran') {
      final String? currentMetodeBayar = data['metode_bayar']?.toString().toLowerCase();
      
      if (currentMetodeBayar != null && (currentMetodeBayar.contains('cash') || currentMetodeBayar.contains('tunai'))) {
        return Container(
          padding: const EdgeInsets.all(20),
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFFF8C00).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFFF8C00).withValues(alpha: 0.3)),
          ),
          child: const Column(
            children: [
              Icon(Icons.access_time_filled, color: Color(0xFFFF8C00), size: 40),
              SizedBox(height: 12),
              Text(
                "Menunggu Konfirmasi Teknisi",
                style: TextStyle(color: Color(0xFFFF8C00), fontSize: 16, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                "Anda telah memilih pembayaran Tunai (Cash). Silakan lakukan pembayaran di toko. Teknisi akan mengonfirmasi pembayaran Anda.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
              ),
            ],
          ),
        );
      }

      return Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFFFF8C00).withValues(alpha: 0.2),
                  const Color(0xFFFF8C00).withValues(alpha: 0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFFF8C00).withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Total Pembayaran",
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Pilih metode pembayaran",
                      style: TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                  ],
                ),
                Text(
                  "Rp ${_formatRupiah(data['total_bayar'] ?? 0)}",
                  style: const TextStyle(
                    color: Color(0xFFFF8C00),
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E6AFB),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _isUpdating || _isProcessingPayment
                  ? null
                  : () => _showUserPaymentMethods(data),
              icon: const Icon(Icons.payment_rounded, color: Colors.white),
              label: const Text(
                "Pilih Metode Pembayaran",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      );
    }

    // ── KHUSUS: Verifikasi Perubahan (teknisi mengubah saat dikerjakan) ──
    if (statusServis == 'verifikasi_perubahan') {
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A8C4E),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: _isUpdating
                  ? null
                  : () => _showConfirmDialog(
                      title: 'Setujui Perubahan',
                      message:
                          'Setujui perubahan biaya yang diajukan teknisi? Teknisi akan melanjutkan pengerjaan.',
                      statusBaru: 'dikerjakan',
                      confirmColor: const Color(0xFF1A8C4E),
                      confirmLabel: 'Setujui',
                      isVerifikasi: true,
                    ),
              icon: const Icon(Icons.check_circle_outline, color: Colors.white),
              label: const Text(
                "Setujui Perubahan",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE53935),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: _isUpdating
                  ? null
                  : () => _showConfirmDialog(
                      title: 'Tolak Perubahan',
                      message:
                          'Tolak perubahan biaya yang diajukan teknisi? Biaya akan kembali ke rincian sebelumnya.',
                      statusBaru: 'dikerjakan',
                      confirmColor: const Color(0xFFE53935),
                      confirmLabel: 'Ya, Tolak',
                    ),
              icon: const Icon(Icons.close_rounded, color: Colors.white),
              label: const Text(
                "Tolak Perubahan",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (!bisaBatalkan) return const SizedBox.shrink();

    return Column(
      children: [
        if (bisaSetujui) ...[
          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A8C4E),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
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
                      isVerifikasi: statusServis == 'menunggu verifikasi',
                    ),
              icon: const Icon(Icons.check_circle_outline, color: Colors.white),
              label: const Text(
                "Setujui Penawaran",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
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
                borderRadius: BorderRadius.circular(8),
              ),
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
            label: const Text(
              "Batalkan Pesanan",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // REVIEW SECTION
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildReviewSection(Map<String, dynamic> data) {
    final skorReview = data['skor_review'];
    final komentarReview = data['komentar_review']?.toString();
    final gambarReview = data['gambar_review']?.toString();
    final bool hasReview = skorReview != null;

    if (hasReview) {
      final bool canEdit = _isWithinThreeDays(
        data['updated_at']?.toString() ?? data['created_at']?.toString(),
      );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle("Ulasan Anda"),
          _buildCard([
            Row(
              children: List.generate(5, (i) {
                final filled = i < (int.tryParse(skorReview.toString()) ?? 0);
                return Icon(
                  filled ? Icons.star : Icons.star_border,
                  color: const Color(0xFFFF8C00),
                  size: 24,
                );
              }),
            ),
            if (komentarReview != null && komentarReview.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                komentarReview,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
            if (gambarReview != null && gambarReview.isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment
                    .centerLeft, // <-- Mengatur posisi objek ke kiri rata
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    gambarReview,
                    height: 150,
                    width: 150,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ],
            if (canEdit) ...[
              const Divider(color: Colors.white10, height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFFF8C00),
                        side: const BorderSide(color: Color(0xFFFF8C00)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () => _showReviewBottomSheet(data),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text("Ubah", style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: _deleteReview,
                      icon: const Icon(Icons.delete_outline, size: 16),
                      label: const Text(
                        "Hapus",
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                "Ulasan dapat diubah/dihapus dalam 3 hari",
                style: TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ] else ...[
              const SizedBox(height: 8),
              const Text(
                "Batas waktu edit ulasan telah berakhir",
                style: TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ],
          ]),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle("Beri Ulasan"),
        SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF8C00),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => _showReviewBottomSheet(data),
            icon: const Icon(Icons.rate_review_outlined, color: Colors.white),
            label: const Text(
              "Beri Ulasan",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  bool _isWithinThreeDays(String? timeStr) {
    if (timeStr == null) return false;
    final time = DateTime.tryParse(timeStr);
    if (time == null) return false;
    return DateTime.now().difference(time).inDays < 3;
  }

  Future<void> _showReviewBottomSheet(Map<String, dynamic> data) async {
    final bool isEdit = data['skor_review'] != null;
    int rating = isEdit
        ? (int.tryParse(data['skor_review'].toString()) ?? 0)
        : 0;
    final commentController = TextEditingController(
      text: isEdit ? (data['komentar_review']?.toString() ?? '') : '',
    );
    String? imageUrl = isEdit ? data['gambar_review']?.toString() : null;
    bool isUploading = false;
    bool isSubmitting = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0A192F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final String ratingText;
            switch (rating) {
              case 1:
                ratingText = "Sangat Buruk";
                break;
              case 2:
                ratingText = "Buruk";
                break;
              case 3:
                ratingText = "Cukup";
                break;
              case 4:
                ratingText = "Puas";
                break;
              case 5:
                ratingText = "Sangat Puas";
                break;
              default:
                ratingText = "Pilih Rating Bintang";
            }

            return Container(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 12,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  // Drag Handle Indicator
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isEdit ? "Ubah Ulasan" : "Beri Ulasan",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(ctx),
                        child: const Icon(Icons.close, color: Colors.white60, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    "Bagaimana kualitas pelayanan kami?",
                    style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 12),
                  
                  // Star selection box
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF020C1B),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(5, (i) {
                            return IconButton(
                              icon: Icon(
                                i < rating ? Icons.star : Icons.star_border,
                                color: const Color(0xFFFF8C00),
                                size: 40,
                              ),
                              onPressed: isSubmitting
                                  ? null
                                  : () => setSheetState(() => rating = i + 1),
                            );
                          }),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          ratingText,
                          style: TextStyle(
                            color: rating == 0 ? Colors.white30 : const Color(0xFFFF8C00),
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  const Text(
                    "Komentar Anda",
                    style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: commentController,
                    enabled: !isSubmitting,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: "Bagikan pengalaman Anda tentang layanan ini...",
                      hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                      filled: true,
                      fillColor: const Color(0xFF020C1B),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: Colors.white10),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: Colors.white10),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: Color(0xFF1E6AFB), width: 1.5),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  const Text(
                    "Foto Pendukung (Opsional)",
                    style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  
                  // Wide modern image uploader
                  if (imageUrl != null)
                    Container(
                      height: 140,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white12),
                        image: DecorationImage(
                          image: NetworkImage(imageUrl!),
                          fit: BoxFit.cover,
                        ),
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: isSubmitting
                                  ? null
                                  : () => setSheetState(() => imageUrl = null),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    GestureDetector(
                      onTap: isSubmitting || isUploading
                          ? null
                          : () async {
                              showModalBottomSheet(
                                context: context,
                                backgroundColor: const Color(0xFF0A192F),
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                                ),
                                builder: (ctx2) {
                                  return SafeArea(
                                    child: Wrap(
                                      children: [
                                        ListTile(
                                          leading: const Icon(Icons.photo_library, color: Colors.white),
                                          title: const Text("Galeri Foto", style: TextStyle(color: Colors.white)),
                                          onTap: () async {
                                            Navigator.pop(ctx2);
                                            setSheetState(() => isUploading = true);
                                            final picker = ImagePicker();
                                            final picked = await picker.pickImage(
                                              source: ImageSource.gallery,
                                              maxWidth: 1200,
                                              imageQuality: 80,
                                            );
                                            if (picked == null) {
                                              setSheetState(() => isUploading = false);
                                              return;
                                            }
                                            try {
                                              final uploadedUrl = await _uploadReviewImage(picked.path);
                                              if (uploadedUrl != null) {
                                                setSheetState(() => imageUrl = uploadedUrl);
                                              }
                                            } finally {
                                              setSheetState(() => isUploading = false);
                                            }
                                          },
                                        ),
                                        ListTile(
                                          leading: const Icon(Icons.camera_alt, color: Colors.white),
                                          title: const Text("Kamera", style: TextStyle(color: Colors.white)),
                                          onTap: () async {
                                            Navigator.pop(ctx2);
                                            setSheetState(() => isUploading = true);
                                            final picker = ImagePicker();
                                            final picked = await picker.pickImage(
                                              source: ImageSource.camera,
                                              maxWidth: 1200,
                                              imageQuality: 80,
                                            );
                                            if (picked == null) {
                                              setSheetState(() => isUploading = false);
                                              return;
                                            }
                                            try {
                                              final uploadedUrl = await _uploadReviewImage(picked.path);
                                              if (uploadedUrl != null) {
                                                setSheetState(() => imageUrl = uploadedUrl);
                                              }
                                            } finally {
                                              setSheetState(() => isUploading = false);
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              );
                            },
                      child: Container(
                        height: 100,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFF020C1B),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: isUploading
                            ? const Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Color(0xFFFF8C00),
                                  ),
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_a_photo_outlined,
                                    color: const Color(0xFFFF8C00).withOpacity(0.8),
                                    size: 28,
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    "Ambil atau Unggah Foto",
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    "Format JPG, PNG (Maks 2MB)",
                                    style: TextStyle(
                                      color: Colors.white30,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: rating == 0
                            ? Colors.grey
                            : const Color(0xFFFF8C00),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      onPressed: (rating == 0 || isSubmitting)
                          ? null
                          : () async {
                              setSheetState(() => isSubmitting = true);
                              try {
                                await _submitReview(
                                  rating,
                                  commentController.text,
                                  imageUrl,
                                );
                                if (ctx.mounted) Navigator.pop(ctx);
                                _refreshDetail();
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Gagal menyimpan ulasan: $e'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              } finally {
                                setSheetState(() => isSubmitting = false);
                              }
                            },
                      icon: isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded, color: Colors.white),
                      label: Text(
                        isSubmitting
                            ? "Menyimpan..."
                            : (isEdit ? "Simpan Perubahan" : "Kirim Ulasan"),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              ),
            );
          },
        );
      },
    );
  }

  Future<String?> _uploadReviewImage(String filePath) async {
    final token = AuthService.accessToken?.replaceAll('"', '').trim();
    if (token == null) return null;

    // ── Kompres gambar jika > 2 MB ─────────────────────────────────
    final file = File(filePath);
    final fileSize = await file.length();
    List<int> imageBytes;
    if (fileSize > 2 * 1024 * 1024) {
      final decoded = img.decodeImage(await file.readAsBytes());
      if (decoded != null) {
        final resized = img.copyResize(decoded, width: 1200);
        imageBytes = img.encodeJpg(resized, quality: 70);
        debugPrint(
          "Gambar dikompres dari ${fileSize ~/ 1024} KB menjadi ${imageBytes.length ~/ 1024} KB",
        );
      } else {
        imageBytes = await file.readAsBytes();
      }
    } else {
      imageBytes = await file.readAsBytes();
    }

    final uri = Uri.parse(
      '${dotenv.env['GATEWAY_URL']}/transaksi/${widget.idTransaksi}/upload-review-gambar',
    );
    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(
      http.MultipartFile.fromBytes(
        'gambar',
        imageBytes,
        filename: 'review.jpg',
      ),
    );

    try {
      final response = await request.send();
      if (response.statusCode == 200) {
        final body = json.decode(await response.stream.bytesToString());
        return body['url'] as String?;
      }
    } catch (e) {
      debugPrint("Upload review image error: $e");
    }
    return null;
  }

  Future<void> _submitReview(
    int rating,
    String comment,
    String? gambarUrl,
  ) async {
    final token = AuthService.accessToken?.replaceAll('"', '').trim();
    if (token == null) throw Exception("Token tidak ditemukan");

    final body = <String, dynamic>{
      'skor_review': rating,
      'komentar_review': comment,
    };
    if (gambarUrl != null && gambarUrl.isNotEmpty) {
      body['gambar_review'] = gambarUrl;
    }

    final response = await http.patch(
      Uri.parse(
        '${dotenv.env['GATEWAY_URL']}/transaksi/${widget.idTransaksi}/review',
      ),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: json.encode(body),
    );

    if (response.statusCode == 200) return;
    final errBody = json.decode(response.body);
    throw Exception(errBody['message'] ?? 'Gagal menyimpan review');
  }

  Future<void> _deleteReview() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Hapus Ulasan',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Apakah Anda yakin ingin menghapus ulasan ini?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Hapus',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final token = AuthService.accessToken?.replaceAll('"', '').trim();
      if (token == null) throw Exception("Token tidak ditemukan");

      final response = await http.delete(
        Uri.parse(
          '${dotenv.env['GATEWAY_URL']}/transaksi/${widget.idTransaksi}/review',
        ),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ulasan berhasil dihapus'),
              backgroundColor: Colors.green,
            ),
          );
        }
        _refreshDetail();
      } else {
        final errBody = json.decode(response.body);
        throw Exception(errBody['message'] ?? 'Gagal menghapus ulasan');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menghapus ulasan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ═════════════════════════════════════════════════════════════════════════
  // STATUS STEP BUILDER
  // ═════════════════════════════════════════════════════════════════════════
  List<Widget> _buildStatusStepWidgets(String statusServis) {
    final int currentIdx = _statusSteps.indexWhere(
      (s) => s['key'] == statusServis,
    );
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
    child: Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: 14,
      ),
    ),
  );

  Widget _buildCard(List<Widget> children) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: const Color(0xFF0A192F),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.white10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget _buildStatusItem(
    String text,
    bool active, {
    bool isCurrent = false,
    bool isError = false,
  }) {
    final Color color = isError
        ? Colors.red
        : (active ? const Color(0xFF1E6AFB) : Colors.grey.shade600);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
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
                color: isError
                    ? Colors.red
                    : (active ? Colors.white : Colors.grey),
                fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
            ),
          ),
          if (isCurrent && !isError)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF1E6AFB).withOpacity(0.15),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xFF1E6AFB).withOpacity(0.4)),
              ),
              child: const Text(
                "Saat ini",
                style: TextStyle(color: Color(0xFF1E6AFB), fontSize: 10),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAntrianCard(
    String title,
    String price,
    String time,
    bool active, {
    VoidCallback? onTap,
  }) {
    final String priceDisplay = (price == '0') ? "Gratis" : "Rp $price";
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF0A192F) : const Color(0xFF020C1B),
          border: Border.all(
            color: active ? const Color(0xFF1E6AFB) : Colors.white10,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              priceDisplay,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 5),
            const Text(
              "Estimasi",
              style: TextStyle(color: Colors.grey, fontSize: 10),
            ),
            Text(
              time,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalRow(Map<String, dynamic> data, List detailList) {
    double totalDetail = 0;
    for (var item in detailList) {
      totalDetail += (item['harga'] as num?)?.toDouble() ?? 0;
    }

    double feeAntrian = 0;
    final String tipe =
        data['tipe_antrian']?.toString().toLowerCase() ?? 'regular';
    if (tipe == 'express') {
      feeAntrian =
          (data['antrian_settings']?['harga_express'] as num?)?.toDouble() ??
          25000;
    } else {
      feeAntrian =
          (data['antrian_settings']?['harga_regular'] as num?)?.toDouble() ?? 0;
    }

    final double totalAkhir = totalDetail + feeAntrian;

    return _buildRincianRow(
      "Total Biaya",
      "Rp ${_formatRupiah(totalAkhir)}",
      isBold: true,
    );
  }

  Widget _buildRincianRow(String title, String val, {bool isBold = false, bool? isVerify}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isVerify != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isVerify ? Colors.green.withOpacity(0.15) : Colors.orange.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: isVerify ? Colors.green.withOpacity(0.4) : Colors.orange.withOpacity(0.4),
                        ),
                      ),
                      child: Text(
                        isVerify ? 'Disetujui' : 'Belum Disetujui',
                        style: TextStyle(
                          color: isVerify ? Colors.greenAccent : Colors.orangeAccent,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              val,
              style: TextStyle(
                color: Colors.white,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                fontSize: isBold ? 15 : 13,
              ),
            ),
          ],
        ),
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: textColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
