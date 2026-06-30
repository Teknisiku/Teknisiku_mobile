import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:teknisiku/pages/user/ajuan_cabang_utama.dart'; // For MapPickerPage
import 'package:latlong2/latlong.dart';
import 'package:image_picker/image_picker.dart';
import 'package:teknisiku/service/ajuan_service.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/utils/file_helper.dart';

class AjuanCabangOwnerPage extends StatefulWidget {
  final String idToko;
  final String namaToko;

  const AjuanCabangOwnerPage({
    super.key,
    required this.idToko,
    required this.namaToko,
  });

  @override
  State<AjuanCabangOwnerPage> createState() => _AjuanCabangOwnerPageState();
}

class _AjuanCabangOwnerPageState extends State<AjuanCabangOwnerPage> {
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
        if (result['address'] != null && result['address'].toString().isNotEmpty) {
          _alamatController.text = result['address'].toString();
        }
      });
    }
  }

  Future<void> _submitAjuan() async {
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
      final String idOwner = AuthService.currentUserProfile?['id_user'] ?? AuthService.currentUserProfile?['id'];

      final cabangResult = await _ajuanService.createCabang(
        idToko: widget.idToko,
        idOwner: idOwner,
        namaCabang: _namaCabangController.text,
        noTelpCabang: _noTelpController.text,
        alamatLengkap: _alamatController.text,
        koordinatGps: _gpsController.text,
        gambarBytes: _gambarCabangBytes!,
        gambarName: _gambarCabangName!,
      );

      if (cabangResult == null) {
        _showMessage("Gagal mendaftarkan cabang baru.");
      } else {
        _showMessage("Cabang baru berhasil diajukan! Mohon tunggu verifikasi admin.");
        if (mounted) {
          Navigator.of(context).pop();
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
          "Tambah Cabang Baru",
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
              "Detail Cabang Baru",
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              "Daftarkan lokasi fisik baru untuk ${widget.namaToko}.",
              style: const TextStyle(color: Colors.white60, fontSize: 14),
            ),
            const SizedBox(height: 32),

            _buildTextInput(
              label: "Nama Cabang",
              hint: "Contoh: Cabang Sekupang",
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
                        readOnly: true,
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
                  : const Text("Kirim Pengajuan Cabang", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
