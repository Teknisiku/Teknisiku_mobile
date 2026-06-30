import 'dart:typed_data';
import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:teknisiku/service/ajuan_service.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/utils/file_helper.dart';

class AjuanCabangUtamaPage extends StatefulWidget {
  final String namaToko;
  final String deskripsiToko;
  final Uint8List? logoBytes;
  final String? logoName;
  final Uint8List? siupBytes;
  final String? siupName;

  const AjuanCabangUtamaPage({
    super.key,
    required this.namaToko,
    required this.deskripsiToko,
    this.logoBytes,
    this.logoName,
    this.siupBytes,
    this.siupName,
  });

  @override
  State<AjuanCabangUtamaPage> createState() => _AjuanCabangUtamaPageState();
}

class _AjuanCabangUtamaPageState extends State<AjuanCabangUtamaPage> {
  final TextEditingController _namaCabangController = TextEditingController();
  final TextEditingController _noTelpController = TextEditingController();
  final TextEditingController _alamatController = TextEditingController();
  final TextEditingController _gpsController = TextEditingController();
  LatLng? _pickedLocation;
  Uint8List? _gambarCabangBytes;
  String? _gambarCabangName;

  final AjuanService _ajuanService = AjuanService();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _namaCabangController.dispose();
    _noTelpController.dispose();
    _alamatController.dispose();
    _gpsController.dispose();
    super.dispose();
  }

  Future<void> _pickGambarCabang() async {
    final pickedImage = await FileHelper.pickImageWithValidation(context, ImageSource.gallery);
    if (pickedImage == null) return;

    final bytes = await pickedImage.readAsBytes();
    setState(() {
      _gambarCabangBytes = bytes;
      _gambarCabangName = pickedImage.name;
    });
  }

  // Fungsi untuk membuka halaman pemilihan lokasi di peta
  Future<void> _pickLocationOnMap() async {
    final Map<String, dynamic>? result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const MapPickerPage(),
      ),
    );

    if (result != null) {
      setState(() {
        _pickedLocation = result['location'] as LatLng;
        _gpsController.text = "${_pickedLocation!.latitude}, ${_pickedLocation!.longitude}";
        
        // Update alamat otomatis jika ada hasil dari pencarian peta
        if (result['address'] != null && result['address'].toString().isNotEmpty) {
          _alamatController.text = result['address'].toString();
        }
      });
    }
  }

  Future<void> _submitAjuan() async {
    // Validasi input
    if (_namaCabangController.text.isEmpty || 
        _noTelpController.text.isEmpty || 
        _alamatController.text.isEmpty || 
        _pickedLocation == null || 
        _gambarCabangBytes == null) {
      _showMessage("Mohon lengkapi semua data cabang!");
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // 1. Buat Toko
      final tokoResult = await _ajuanService.createToko(
        namaToko: widget.namaToko,
        deskripsi: widget.deskripsiToko,
        logoBytes: widget.logoBytes!,
        logoName: widget.logoName!,
        siupBytes: widget.siupBytes!,
        siupName: widget.siupName!,
      );

      if (tokoResult == null) {
        _showMessage("Gagal mendaftarkan toko. Silakan coba lagi.");
        setState(() => _isSubmitting = false);
        return;
      }

      final String idToko = (tokoResult['id_toko'] ?? tokoResult['id']).toString();
      final String idOwner = AuthService.currentUserProfile?['id_user'] ?? AuthService.currentUserProfile?['id'];

      // 2. Buat Cabang Utama
      final cabangResult = await _ajuanService.createCabang(
        idToko: idToko,
        idOwner: idOwner,
        namaCabang: _namaCabangController.text,
        noTelpCabang: _noTelpController.text,
        alamatLengkap: _alamatController.text,
        koordinatGps: _gpsController.text,
        gambarBytes: _gambarCabangBytes!,
        gambarName: _gambarCabangName!,
      );

      if (cabangResult == null) {
        _showMessage("Toko terdaftar, tapi gagal mendaftarkan cabang utama.");
      } else {
        _showMessage("Pengajuan kemitraan berhasil dikirim! Mohon tunggu verifikasi admin.");
        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      }
    } catch (e) {
      _showMessage("Terjadi kesalahan: $e");
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: const Color(0xFF1E6AFB)),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);
    const Color accentBlue = Color(0xFF1E6AFB);
    const Color accentOrange = Color(0xFFFF8C00);

    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Langkah Terakhir",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Detail Cabang Utama",
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              "Daftarkan lokasi fisik utama untuk ${widget.namaToko}.",
              style: const TextStyle(color: Colors.white60, fontSize: 14),
            ),
            const SizedBox(height: 32),

            _buildTextInput(
              label: "Nama Cabang Utama",
              hint: "Contoh: Cabang Pusat Batam",
              controller: _namaCabangController,
            ),
            
            _buildTextInput(
              label: "Nomor Telepon Cabang",
              hint: "Contoh: 08123456789",
              controller: _noTelpController,
              keyboardType: TextInputType.phone,
            ),

            _buildTextInput(
              label: "Alamat Lengkap",
              hint: "Masukkan alamat lengkap jalan, nomor, dan kelurahan...",
              controller: _alamatController,
              maxLines: 3,
            ),

            // Field GPS dengan tombol pencarian peta
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Koordinat GPS", style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _gpsController,
                        readOnly: true, // User tidak input manual, lewat 'peta'
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: "Latitude, Longitude",
                          hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
                          filled: true,
                          fillColor: const Color(0xFF0A192F),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.all(16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    InkWell(
                      onTap: _pickLocationOnMap,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: accentOrange,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.map_rounded, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                if (_pickedLocation != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    height: 150,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white10),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: _pickedLocation!,
                        initialZoom: 15,
                        interactionOptions: const InteractionOptions(flags: InteractiveFlag.none), // Non-interaktif untuk preview
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.teknisiku',
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: _pickedLocation!,
                              width: 40,
                              height: 40,
                              child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ),

            _buildUploadCard(
              label: "Foto Tampak Depan Cabang",
              hint: "Gunakan foto asli toko Anda",
              fileName: _gambarCabangName,
              onTap: _pickGambarCabang,
            ),

            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitAjuan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSubmitting 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text("Selesaikan Pendaftaran", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextInput({required String label, required String hint, required TextEditingController controller, int maxLines = 1, TextInputType keyboardType = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
              filled: true,
              fillColor: const Color(0xFF0A192F),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white10)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white10)),
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadCard({required String label, required String hint, required String? fileName, required VoidCallback onTap}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 10),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFF0A192F), borderRadius: BorderRadius.circular(12), border: Border.all(color: fileName != null ? const Color(0xFFFF8C00).withOpacity(0.4) : Colors.white10)),
            child: Row(
              children: [
                Icon(fileName != null ? Icons.check_circle : Icons.add_a_photo, color: fileName != null ? const Color(0xFFFF8C00) : const Color(0xFF1E6AFB)),
                const SizedBox(width: 16),
                Expanded(child: Text(fileName ?? hint, style: TextStyle(color: fileName != null ? Colors.white : Colors.white54, fontSize: 14))),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// --- HALAMAN PEMILIH LOKASI (MAP PICKER) ---
class MapPickerPage extends StatefulWidget {
  const MapPickerPage({super.key});

  @override
  State<MapPickerPage> createState() => _MapPickerPageState();
}

class _MapPickerPageState extends State<MapPickerPage> {
  LatLng _currentPosition = const LatLng(-6.2088, 106.8456); // Default: Jakarta
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = false;
  List<dynamic> _suggestions = [];
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _determinePosition();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // Mengambil lokasi GPS pengguna
  Future<void> _determinePosition() async {
    setState(() => _isLoading = true);
    try {
      bool serviceEnabled;
      LocationPermission permission;

      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showError("Layanan lokasi dinonaktifkan.");
        return;
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showError("Izin lokasi ditolak.");
          return;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        _showError("Izin lokasi ditolak permanen.");
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      
      final newLatLng = LatLng(position.latitude, position.longitude);
      setState(() {
        _currentPosition = newLatLng;
      });
      _mapController.move(newLatLng, 15);
    } catch (e) {
      _showError("Gagal mengambil lokasi: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Fungsi Pencarian Alamat menggunakan Nominatim (OSM)
  Future<void> _searchLocation(String query) async {
    if (query.isEmpty) {
      setState(() => _suggestions = []);
      return;
    }
    
    try {
      final url = Uri.parse(
        "https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(query)}&format=json&limit=5"
      );
      
      final response = await http.get(url, headers: {
        'User-Agent': 'TeknisiKu_App_PBL_Project',
        'Accept': 'application/json',
      });
      
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        setState(() {
          _suggestions = data;
        });
      }
    } catch (e) {
      debugPrint("Search error: $e");
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _searchLocation(query);
    });
  }

  void _selectSuggestion(dynamic suggestion) {
    final lat = double.parse(suggestion['lat']);
    final lon = double.parse(suggestion['lon']);
    final newLatLng = LatLng(lat, lon);
    
    setState(() {
      _currentPosition = newLatLng;
      _suggestions = [];
      _searchController.text = suggestion['display_name'];
    });
    
    _mapController.move(newLatLng, 16);
    FocusScope.of(context).unfocus();
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF020C1B),
        title: const Text("Pilih Lokasi Cabang", style: TextStyle(color: Colors.white, fontSize: 16)),
        leading: IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(context)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, {
              'location': _currentPosition,
              'address': _searchController.text,
            }),
            child: const Text("PILIH", style: TextStyle(color: Color(0xFFFF8C00), fontWeight: FontWeight.bold)),
          )
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentPosition,
              initialZoom: 14,
              onPositionChanged: (position, hasGesture) {
                if (hasGesture) {
                  _currentPosition = position.center!;
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.teknisiku',
              ),
            ],
          ),
          // Center Pin Marker (Overlay)
          const Center(
            child: Padding(
              padding: EdgeInsets.only(bottom: 35),
              child: Icon(Icons.location_on, color: Color(0xFFFF8C00), size: 45),
            ),
          ),
          // Search Bar & Suggestions
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10, offset: const Offset(0, 2))],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search, color: Colors.grey),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: _onSearchChanged,
                          style: const TextStyle(color: Colors.black87, fontSize: 14),
                          decoration: const InputDecoration(
                            hintText: "Cari alamat atau tempat...",
                            hintStyle: TextStyle(color: Colors.grey),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      if (_isLoading)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                ),
                if (_suggestions.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10)],
                    ),
                    constraints: const BoxConstraints(maxHeight: 200),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _suggestions.length,
                      itemBuilder: (context, index) {
                        final suggestion = _suggestions[index];
                        return ListTile(
                          title: Text(
                            suggestion['display_name'],
                            style: const TextStyle(fontSize: 13, color: Colors.black87),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _selectSuggestion(suggestion),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          // Bottom Hint
          Positioned(
            bottom: 24,
            left: 16,
            right: 16,
            child: Card(
              color: const Color(0xFF0A192F),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Color(0xFF1E6AFB), size: 18),
                    SizedBox(width: 10),
                    Expanded(child: Text("Geser peta untuk menyesuaikan pin ke lokasi cabang Anda", style: TextStyle(color: Colors.white70, fontSize: 12))),
                  ],
                ),
              ),
            ),
          ),
          // GPS FAB
          Positioned(
            bottom: 90,
            right: 16,
            child: FloatingActionButton(
              backgroundColor: const Color(0xFF1E6AFB),
              mini: true,
              onPressed: _determinePosition,
              child: const Icon(Icons.my_location, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
