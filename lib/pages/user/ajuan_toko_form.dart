import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:teknisiku/pages/user/ajuan_cabang_utama.dart';

class AjuanTokoForm extends StatefulWidget {
  const AjuanTokoForm({super.key});

  @override
  State<AjuanTokoForm> createState() => _AjuanTokoFormState();
}

class _AjuanTokoFormState extends State<AjuanTokoForm> {
  // Controller untuk menangani input teks
  final TextEditingController _namaTokoController = TextEditingController();
  final TextEditingController _deskripsiController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  // State untuk file Logo Toko
  Uint8List? _logoBytes;
  String? _logoName;

  // State untuk file Surat Izin Usaha
  Uint8List? _siupBytes;
  String? _siupName;

  @override
  void dispose() {
    _namaTokoController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  // Fungsi untuk memilih Logo Toko (Gambar)
  Future<void> _pickLogo(ImageSource source) async {
    final pickedImage = await _imagePicker.pickImage(source: source);
    if (pickedImage == null) return;

    final bytes = await pickedImage.readAsBytes();
    setState(() {
      _logoBytes = bytes;
      _logoName = pickedImage.name;
    });
  }

  // Fungsi untuk memilih Dokumen SIUP (PDF atau Gambar)
  Future<void> _pickSIUP() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true, // Memastikan bytes terisi untuk web/beberapa platform mobile
      );

      if (result != null) {
        final platformFile = result.files.single;
        
        if (platformFile.bytes != null) {
          setState(() {
            _siupBytes = platformFile.bytes;
            _siupName = platformFile.name;
          });
        } else if (platformFile.path != null) {
          // Fallback untuk mobile jika bytes kosong, baca langsung dari path
          final bytes = await File(platformFile.path!).readAsBytes();
          setState(() {
            _siupBytes = bytes;
            _siupName = platformFile.name;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal memilih file: $e")),
        );
      }
    }
  }

  void _showLogoOptions() {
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
                  _pickLogo(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.white),
                title: const Text("Kamera", style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _pickLogo(ImageSource.camera);
                },
              ),
              if (_logoBytes != null)
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.redAccent),
                  title: const Text("Hapus Logo", style: TextStyle(color: Colors.redAccent)),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _logoBytes = null;
                      _logoName = null;
                    });
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _showSIUPOptions() {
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
                leading: const Icon(Icons.upload_file, color: Colors.white),
                title: const Text("Pilih Dokumen (PDF/Gambar)", style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _pickSIUP();
                },
              ),
              if (_siupBytes != null)
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.redAccent),
                  title: const Text("Hapus Dokumen", style: TextStyle(color: Colors.redAccent)),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _siupBytes = null;
                      _siupName = null;
                    });
                  },
                ),
            ],
          ),
        );
      },
    );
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
          "Ajukan Pembuatan Toko",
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
              "Registrasi Toko",
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              "Lengkapi dokumen di bawah untuk mendaftarkan toko fisik Anda ke dalam sistem kemitraan TeknisiKu.",
              style: TextStyle(color: Colors.white60, fontSize: 14),
            ),
            const SizedBox(height: 32),
            
            // 1. INPUT: Nama Toko
            _buildTextInput(
              label: "Nama Toko / Brand",
              hint: "Contoh: TeknisiKu Mandiri Utama",
              controller: _namaTokoController,
            ),
            
            // 2. INPUT: Deskripsi Toko
            _buildTextInput(
              label: "Deskripsi Singkat Toko",
              hint: "Jelaskan layanan spesialisasi toko Anda (cth: Service khusus Apple produk, perbaikan micro-soldering, dll)...",
              controller: _deskripsiController,
              maxLines: 4,
            ),

            // Label Pemisah Kategori Berkas Upload
            const Padding(
              padding: EdgeInsets.only(bottom: 16, top: 8),
              child: Row(
                children: [
                  Icon(Icons.drive_folder_upload_rounded, color: accentOrange, size: 18),
                  SizedBox(width: 8),
                  Text(
                    "Dokumen & Media Pendukung",
                    style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            
            // 3. INPUT UPLOAD: Logo Toko
            _buildUploadCard(
              label: "Logo Toko (Gambar)",
              hint: "Format PNG, JPG maks 2MB",
              fileName: _logoName,
              icon: Icons.image_rounded,
              onTap: _showLogoOptions,
            ),

            // 4. INPUT UPLOAD: Surat Izin Usaha (SIUP/NIB)
            _buildUploadCard(
              label: "Surat Izin Usaha / Dokumen Legalitas",
              hint: "Format PDF atau Gambar scan jelas",
              fileName: _siupName,
              icon: Icons.gavel_rounded,
              onTap: _showSIUPOptions,
            ),
            
            const SizedBox(height: 24),
            
            // TOMBOL SUBMIT
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  // Validasi Input Sederhana
                  if (_namaTokoController.text.isEmpty || _deskripsiController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Mohon lengkapi formulir teks terlebih dahulu!"),
                        backgroundColor: Colors.redAccent,
                      ),
                    );
                    return;
                  }

                  if (_logoBytes == null || _siupBytes == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Mohon lengkapi dokumen yang diperlukan!"),
                        backgroundColor: Colors.redAccent,
                      ),
                    );
                    return;
                  }

                  // Navigasi ke Halaman Ajukan Cabang Utama
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AjuanCabangUtamaPage( // Keep this navigation
                        namaToko: _namaTokoController.text, // Pass data
                        deskripsiToko: _deskripsiController.text, // Pass data
                        logoBytes: _logoBytes, // Pass data
                        logoName: _logoName, // Pass data
                        siupBytes: _siupBytes, // Pass data
                        siupName: _siupName, // Pass data
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text(
                  "Kirim Berkas Pengajuan",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // Widget Pembantu untuk Text Input Form
  Widget _buildTextInput({
    required String label, 
    required String hint, 
    required TextEditingController controller,
    int maxLines = 1
  }) {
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
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.white24, fontSize: 13, height: 1.4),
              filled: true,
              fillColor: const Color(0xFF0A192F),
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
                borderSide: const BorderSide(color: Color(0xFF1E6AFB), width: 1.5),
              ),
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
        ],
      ),
    );
  }

  // Widget Pembantu untuk Desain Tombol Upload Berkas (Estetika Deep Blue Custom)
  Widget _buildUploadCard({
    required String label,
    required String hint,
    required String? fileName,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final bool isFileUploaded = fileName != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF0A192F),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isFileUploaded ? const Color(0xFFFF8C00).withOpacity(0.4) : Colors.white10,
                  style: BorderStyle.solid,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isFileUploaded 
                          ? const Color(0xFFFF8C00).withOpacity(0.1)
                          : const Color(0xFF1E6AFB).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isFileUploaded ? Icons.check_circle_rounded : icon, 
                      color: isFileUploaded ? const Color(0xFFFF8C00) : const Color(0xFF1E6AFB), 
                      size: 24
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isFileUploaded ? fileName : "Pilih dan Unggah File",
                          style: TextStyle(
                            color: isFileUploaded ? Colors.white : Colors.white54, 
                            fontSize: 14,
                            fontWeight: isFileUploaded ? FontWeight.w600 : FontWeight.normal
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isFileUploaded ? "Ketuk untuk mengubah atau menghapus" : hint,
                          style: const TextStyle(color: Colors.grey, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white24, size: 14),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}