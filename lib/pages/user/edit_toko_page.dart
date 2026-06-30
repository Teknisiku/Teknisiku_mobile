import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:teknisiku/service/ajuan_service.dart';
import 'package:teknisiku/utils/file_helper.dart';

class EditTokoPage extends StatefulWidget {
  final Map<String, dynamic> toko;

  const EditTokoPage({super.key, required this.toko});

  @override
  State<EditTokoPage> createState() => _EditTokoPageState();
}

class _EditTokoPageState extends State<EditTokoPage> {
  final TextEditingController _namaTokoController = TextEditingController();
  final TextEditingController _deskripsiController = TextEditingController();
  Uint8List? _logoBytes;
  String? _logoName;
  String? _currentLogoUrl;
  String? _currentSiupUrl;

  final AjuanService _ajuanService = AjuanService();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _namaTokoController.text = widget.toko['nama_toko'] ?? "";
    _deskripsiController.text = widget.toko['deskripsi'] ?? "";
    _currentLogoUrl = widget.toko['logo_toko'];
    _currentSiupUrl = widget.toko['surat_izin_usaha'];
  }

  @override
  void dispose() {
    _namaTokoController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _pickLogo(ImageSource source) async {
    final pickedImage = await FileHelper.pickImageWithValidation(context, source);
    if (pickedImage == null) return;

    final bytes = await pickedImage.readAsBytes();
    setState(() {
      _logoBytes = bytes;
      _logoName = pickedImage.name;
    });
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
                  title: const Text("Hapus Logo Baru", style: TextStyle(color: Colors.redAccent)),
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

  Future<void> _submitUpdate() async {
    if (_namaTokoController.text.isEmpty || _deskripsiController.text.isEmpty) {
      _showMessage("Mohon lengkapi formulir teks terlebih dahulu!");
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final result = await _ajuanService.updateToko(
        idToko: widget.toko['id_toko'].toString(),
        nama_toko: _namaTokoController.text,
        deskripsi: _deskripsiController.text,
        logoBytes: _logoBytes,
        logoName: _logoName,
      );

      if (result != null) {
        _showMessage("Informasi toko berhasil diperbarui!");
        if (mounted) Navigator.pop(context, true);
      } else {
        _showMessage("Gagal memperbarui informasi toko.");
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
          "Edit Toko Saya",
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
              "Informasi Toko",
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              "Perbarui detail informasi toko Anda di bawah ini.",
              style: TextStyle(color: Colors.white60, fontSize: 14),
            ),
            const SizedBox(height: 32),
            
            _buildTextInput(
              label: "Nama Toko / Brand",
              hint: "Contoh: TeknisiKu Mandiri Utama",
              controller: _namaTokoController,
            ),
            
            _buildTextInput(
              label: "Deskripsi Singkat Toko",
              hint: "Jelaskan layanan spesialisasi toko Anda...",
              controller: _deskripsiController,
              maxLines: 4,
            ),

            const Padding(
              padding: EdgeInsets.only(bottom: 16, top: 8),
              child: Row(
                children: [
                  Icon(Icons.drive_folder_upload_rounded, color: accentOrange, size: 18),
                  SizedBox(width: 8),
                  Text(
                    "Dokumen & Media",
                    style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            
            _buildUploadCard(
              label: "Logo Toko (Gambar)",
              hint: "Ubah logo toko Anda",
              fileName: _logoName,
              currentUrl: _currentLogoUrl,
              icon: Icons.image_rounded,
              onTap: _showLogoOptions,
            ),

            // Read-only SIUP
            _buildUploadCard(
              label: "Surat Izin Usaha / Dokumen Legalitas",
              hint: "Dokumen legal tidak dapat diubah",
              fileName: "Dokumen Terverifikasi",
              currentUrl: _currentSiupUrl,
              icon: Icons.gavel_rounded,
              onTap: () {
                 _showMessage("Dokumen legalitas tidak dapat diubah secara mandiri.");
              },
              isReadOnly: true,
            ),
            
            const SizedBox(height: 24),
            
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitUpdate,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: _isSubmitting 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text(
                      "Simpan Perubahan",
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
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white10)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white10)),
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

  Widget _buildUploadCard({
    required String label,
    required String hint,
    required String? fileName,
    String? currentUrl,
    required IconData icon,
    required VoidCallback onTap,
    bool isReadOnly = false,
  }) {
    final bool isFileUploaded = fileName != null && fileName != "Dokumen Terverifikasi";
    final bool hasCurrentData = currentUrl != null || isReadOnly;

    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          InkWell(
            onTap: isReadOnly ? null : onTap,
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
                      color: (isFileUploaded || hasCurrentData)
                          ? (isReadOnly ? Colors.green.withOpacity(0.1) : const Color(0xFFFF8C00).withOpacity(0.1))
                          : const Color(0xFF1E6AFB).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isReadOnly ? Icons.verified_user_rounded : (isFileUploaded || hasCurrentData ? Icons.check_circle_rounded : icon), 
                      color: isReadOnly ? Colors.green : (isFileUploaded || hasCurrentData ? const Color(0xFFFF8C00) : const Color(0xFF1E6AFB)), 
                      size: 24
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isFileUploaded ? fileName : (isReadOnly ? "Dokumen Terverifikasi" : "Sudah Ada (Ketuk untuk ubah)"),
                          style: TextStyle(
                            color: (isFileUploaded || hasCurrentData) ? Colors.white : Colors.white54, 
                            fontSize: 14,
                            fontWeight: (isFileUploaded || hasCurrentData) ? FontWeight.w600 : FontWeight.normal
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isReadOnly ? "Dokumen legalitas terkunci" : (isFileUploaded ? "Ketuk untuk mengubah" : hint),
                          style: const TextStyle(color: Colors.grey, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  if (!isReadOnly) const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white24, size: 14),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
