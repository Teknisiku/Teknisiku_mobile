import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/konsultasi_service.dart';
import 'package:teknisiku/components/device_picker_modal.dart';
import 'package:teknisiku/utils/file_helper.dart';

class KonsultasiPage extends StatefulWidget {
  final String? idCabang;
  final String? initialDeviceId;

  const KonsultasiPage({super.key, this.idCabang, this.initialDeviceId});

  @override
  State<KonsultasiPage> createState() => _KonsultasiPageState();
}

class _KonsultasiPageState extends State<KonsultasiPage> {
  final AuthService _authService = AuthService();
  final KonsultasiService _konsultasiService = KonsultasiService();
  
  // Controller & State Form
  final TextEditingController _deskripsiController = TextEditingController();
  String? _selectedPerangkat;
  String _jenisLayanan = 'regular'; 

  final List<File> _listGambarKonsultasi = [];
  List<dynamic> _userDevices = [];
  Map<String, dynamic>? _antrianSettings;
  bool _isLoadingDevices = true;
  bool _isLoadingSettings = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedPerangkat = widget.initialDeviceId;
    _fetchUserDevices();
    _fetchAntrianSettings();
  }

  Future<void> _fetchAntrianSettings() async {
    if (widget.idCabang == null) {
      if (mounted) setState(() => _isLoadingSettings = false);
      return;
    }
    final settings = await _konsultasiService.getAntrianSettingsByCabang(widget.idCabang!);
    if (mounted) {
      setState(() {
        _antrianSettings = settings;
        _isLoadingSettings = false;
        // Jika express tidak aktif tapi terpilih, reset ke regular
        if (_antrianSettings != null && _antrianSettings!['is_express_active'] == false && _jenisLayanan == 'express') {
          _jenisLayanan = 'regular';
        }
      });
    }
  }

  Future<void> _fetchUserDevices() async {
    final devices = await _authService.getUserDevices();
    if (mounted) {
      setState(() {
        _userDevices = devices;
        _isLoadingDevices = false;
      });
    }
  }

  @override
  void dispose() {
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _pilihGambar(ImageSource source) async {
    if (_listGambarKonsultasi.length >= 5) {
      _showSnackBar("Maksimal mengunggah 5 foto kerusakan", Colors.redAccent);
      return;
    }

    final XFile? image = await FileHelper.pickImageWithValidation(context, source);
    if (image != null) {
      setState(() {
        _listGambarKonsultasi.add(File(image.path));
      });
    }
  }

  void _showImageOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0A192F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.white),
                title: const Text("Galeri", style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _pilihGambar(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.white),
                title: const Text("Kamera", style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _pilihGambar(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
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
              _selectedPerangkat = device['id_perangkat']?.toString();
            });
          },
        ),
      ),
    );
  }

  void _hapusFoto(int index) {
    setState(() {
      _listGambarKonsultasi.removeAt(index);
    });
  }

  Future<void> _submit() async {
    final noTelp = AuthService.currentUserProfile?['no_telp']?.toString() ?? '';
    if (noTelp.trim().isEmpty) {
      _showSnackBar("Anda harus memiliki nomor telepon untuk melakukan konsultasi. Perbarui profil Anda terlebih dahulu.", Colors.redAccent);
      return;
    }
    if (_selectedPerangkat == null) {
      _showSnackBar("Mohon pilih perangkat terlebih dahulu!", Colors.redAccent);
      return;
    }
    if (widget.idCabang == null) {
      _showSnackBar("ID Cabang tidak ditemukan!", Colors.redAccent);
      return;
    }
    if (_deskripsiController.text.trim().isEmpty) {
      _showSnackBar("Deskripsi kerusakan tidak boleh kosong!", Colors.redAccent);
      return;
    }

    setState(() => _isSubmitting = true);

    final result = await _konsultasiService.submitKonsultasi(
      idPerangkat: _selectedPerangkat!,
      idCabang: widget.idCabang!,
      tipeAntrian: _jenisLayanan,
      deskripsiKonsultasi: _deskripsiController.text.trim(),
      gambarList: _listGambarKonsultasi,
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (result != null) {
        _showSnackBar("Konsultasi berhasil diajukan! Menunggu tanggapan teknisi.", const Color(0xFFFF8C00));
        Navigator.pop(context);
      } else {
        _showSnackBar("Gagal mengajukan konsultasi. Coba lagi nanti.", Colors.redAccent);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);
    const Color secondaryBg = Color(0xFF0A192F);
    const Color accentBlue = Color(0xFF1E6AFB);
    const Color accentOrange = Color(0xFFFF8C00);

    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Form Konsultasi & Servis",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoadingDevices || _isLoadingSettings
          ? const Center(child: CircularProgressIndicator(color: accentOrange))
          : RefreshIndicator(
        color: accentOrange,
        onRefresh: () async {
          await _fetchUserDevices();
          await _fetchAntrianSettings();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Mulai Konsultasi Anda",
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                "Jelaskan kendala perangkat Anda secara detail. Teknisi kami akan segera menganalisis kerusakan.",
                style: TextStyle(color: Colors.white60, fontSize: 14),
              ),
              const SizedBox(height: 32),

              // 1. INPUT: Pilih Perangkat Bermasalah
              const Text("Pilih Perangkat Saya", style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              _buildDeviceSelector(),
              const SizedBox(height: 24),

              // 2. INPUT: Jenis Layanan (Regular / Express)
              const Text("Jenis Layanan Antrean", style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildLayananCard(
                      title: "Regular Service",
                      subtitle: _antrianSettings?['estimasi_regular'] ?? "Estimasi 2-4 Hari",
                      price: _antrianSettings?['harga_regular'] ?? 0,
                      value: "regular",
                      icon: Icons.access_time_rounded,
                      activeColor: accentBlue,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildLayananCard(
                      title: "Express Service",
                      subtitle: _antrianSettings?['estimasi_express'] ?? "Selesai dalam 1 Hari",
                      price: _antrianSettings?['harga_express'] ?? 25000,
                      value: "express",
                      icon: Icons.bolt_rounded,
                      activeColor: accentOrange,
                      isActive: _antrianSettings?['is_express_active'] ?? false,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // 3. INPUT UPLOAD: Banyak Gambar Kerusakan (gambar_konsultasi)
              const Text("Foto Kerusakan Perangkat (Maks 5)", style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    // Tombol Utama pemicu tambah foto
                    InkWell(
                      onTap: _showImageOptions,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: secondaryBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate_rounded, color: accentBlue, size: 28),
                            SizedBox(height: 4),
                            Text("Upload", style: TextStyle(color: Colors.white38, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Render List Gambar yang berhasil ditambahkan
                    ...List.generate(_listGambarKonsultasi.length, (index) {
                      return Container(
                        margin: const EdgeInsets.only(right: 12),
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: secondaryBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: accentOrange.withOpacity(0.3)),
                          image: DecorationImage(
                            image: FileImage(_listGambarKonsultasi[index]),
                            fit: BoxFit.cover,
                          ),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Tombol Delete Berkas
                            Positioned(
                              top: 2,
                              right: 2,
                              child: GestureDetector(
                                onTap: () => _hapusFoto(index),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  padding: const EdgeInsets.all(2),
                                  child: const Icon(Icons.close_rounded, color: Colors.redAccent, size: 14),
                                ),
                              ),
                            )
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 4. INPUT: Deskripsi Keluhan Konsultasi
              const Text("Deskripsi Kerusakan / Keluhan", style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              TextField(
                controller: _deskripsiController,
                maxLines: 5,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: "Contoh: Laptop mati total setelah terkena cipratan air, indikator charger tidak menyala sama sekali...",
                  hintStyle: const TextStyle(color: Colors.white24, fontSize: 13, height: 1.4),
                  filled: true,
                  fillColor: secondaryBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.white10),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.white10),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: accentBlue, width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
              const SizedBox(height: 40),

              // TOMBOL AJUAN KONSULTASI
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: _isSubmitting 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                    "Ajukan Konsultasi Sekarang",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeviceSelector() {
    Map<String, dynamic>? selectedDevice;
    if (_selectedPerangkat != null && _userDevices.isNotEmpty) {
      for (var d in _userDevices) {
        if (d['id_perangkat'].toString() == _selectedPerangkat.toString()) {
          selectedDevice = d;
          break;
        }
      }
    }
        
    final bool hasDevice = selectedDevice != null;

    return InkWell(
      onTap: _showDevicePicker,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            Icon(
              hasDevice ? Icons.laptop_mac : Icons.add_to_queue,
              color: hasDevice ? const Color(0xFFFF8C00) : Colors.white38,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasDevice ? (selectedDevice!['nama'] ?? "Tanpa Nama") : "Pilih Perangkat Anda",
                    style: TextStyle(
                      color: hasDevice ? Colors.white : Colors.white54,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    hasDevice 
                      ? "${selectedDevice!['merk'] ?? '-'} - ${selectedDevice!['model'] ?? '-'}"
                      : "Beritahu teknisi perangkat apa yang bermasalah",
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 14),
          ],
        ),
      ),
    );
  }

  // Widget Pembantu Khusus Pemilihan Tipe Layanan (Custom Card Radio)
  Widget _buildLayananCard({
    required String title,
    required String subtitle,
    required dynamic price,
    required String value,
    required IconData icon,
    required Color activeColor,
    bool isActive = true,
  }) {
    final bool isSelected = _jenisLayanan == value;
    final num priceNum = (price is String) ? (num.tryParse(price) ?? 0) : (price as num? ?? 0);
    final String priceStr = (priceNum == 0) ? "Gratis" : "Rp ${NumberFormat('#,###', 'id').format(priceNum)}";

    return Opacity(
      opacity: isActive ? 1.0 : 0.5,
      child: InkWell(
        onTap: isActive ? () {
          setState(() {
            _jenisLayanan = value;
          });
        } : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0A192F),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? activeColor : Colors.white10,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, color: isSelected ? activeColor : Colors.white38, size: 22),
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: isSelected ? activeColor : Colors.white38, width: 2),
                      color: isSelected ? activeColor : Colors.transparent,
                    ),
                    child: isSelected
                        ? const Icon(Icons.circle, size: 8, color: Color(0xFF0A192F))
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                priceStr,
                style: TextStyle(color: activeColor, fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.grey, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
