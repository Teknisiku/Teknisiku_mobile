import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:teknisiku/service/perangkat_service.dart';

class TambahPerangkatUtuhPage extends StatefulWidget {
  final Map<String, dynamic>? device; // Parameter opsional untuk mode edit

  const TambahPerangkatUtuhPage({super.key, this.device});

  @override
  State<TambahPerangkatUtuhPage> createState() =>
      _TambahPerangkatUtuhPageState();
}

class _TambahPerangkatUtuhPageState extends State<TambahPerangkatUtuhPage> {
  final PerangkatService _perangkatService = PerangkatService();
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _deskripsiController = TextEditingController();
  final TextEditingController _merkController = TextEditingController();
  final TextEditingController _modelController = TextEditingController();
  final TextEditingController _snController = TextEditingController();

  Uint8List? _imageBytes; // Menggunakan bytes agar kompatibel Web & Mobile
  String? _imageExtension;
  String? _networkImageUrl;
  bool _imageDeleted = false; 

  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;
  bool _isEditMode = false;
  bool _canEdit = true;

  @override
  void initState() {
    super.initState();
    if (widget.device != null) {
      _isEditMode = true;
      _namaController.text = widget.device!['nama'] ?? '';
      _merkController.text = widget.device!['merk'] ?? '';
      _modelController.text = widget.device!['model'] ?? '';
      _snController.text = widget.device!['serial_number'] ?? '';
      _deskripsiController.text = widget.device!['deskripsi'] ?? '';
      _networkImageUrl = widget.device!['foto_perangkat'];

      final status = (widget.device!['status'] ?? 'normal').toString().toLowerCase();
      if (status != 'normal') {
        _canEdit = false;
      }
    }
  }

  // Fungsi untuk mengambil gambar
  Future<void> _pickImage() async {
    if (!_canEdit) return;
    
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
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
                  if (pickedFile != null) {
                    final bytes = await pickedFile.readAsBytes();
                    setState(() {
                      _imageBytes = bytes;
                      _imageExtension = pickedFile.name.split('.').last;
                      _imageDeleted = false;
                    });
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.white),
                title: const Text("Kamera", style: TextStyle(color: Colors.white)),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? pickedFile = await _picker.pickImage(source: ImageSource.camera);
                  if (pickedFile != null) {
                    final bytes = await pickedFile.readAsBytes();
                    setState(() {
                      _imageBytes = bytes;
                      _imageExtension = pickedFile.name.split('.').last;
                      _imageDeleted = false;
                    });
                  }
                },
              ),
              if (_imageBytes != null || _networkImageUrl != null)
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.redAccent),
                  title: const Text("Hapus Foto", style: TextStyle(color: Colors.redAccent)),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _imageBytes = null;
                      _networkImageUrl = null;
                      _imageDeleted = true; 
                    });
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _simpanPerangkat() async {
    if (!_canEdit) return;

    if (_namaController.text.isEmpty ||
        _merkController.text.isEmpty ||
        _modelController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Nama, Merk, dan Model wajib diisi")),
      );
      return;
    }

    setState(() => _isLoading = true);

    bool success;
    if (_isEditMode) {
      success = await _perangkatService.updateDevice(
        idPerangkat: widget.device!['id_perangkat'].toString(),
        nama: _namaController.text,
        merk: _merkController.text,
        model: _modelController.text,
        deskripsi: _deskripsiController.text,
        serialNumber: _snController.text,
        imageBytes: _imageBytes,
        ext: _imageExtension,
        deleteExistingImage: _imageDeleted,
      );
    } else {
      success = await _perangkatService.addDevice(
        nama: _namaController.text,
        merk: _merkController.text,
        model: _modelController.text,
        deskripsi: _deskripsiController.text,
        serialNumber: _snController.text,
        imageBytes: _imageBytes,
        ext: _imageExtension,
      );
    }

    setState(() => _isLoading = false);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(_isEditMode
                  ? "Perangkat berhasil diperbarui"
                  : "Perangkat berhasil ditambahkan")),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Gagal menyimpan data perangkat")),
        );
      }
    }
  }

  Future<void> _hapusPerangkat() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        title: const Text("Hapus Perangkat", style: TextStyle(color: Colors.white)),
        content: const Text("Apakah Anda yakin ingin menghapus perangkat ini?",
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Batal")),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Hapus", style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      final success = await _perangkatService.deleteDevice(widget.device!['id_perangkat'].toString());
      setState(() => _isLoading = false);

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Perangkat berhasil dihapus")),
          );
          Navigator.pop(context, true);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Gagal menghapus perangkat")),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020B17),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _isEditMode ? 'Detail Perangkat' : 'Tambah Perangkat',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          if (_isEditMode && _canEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: _isLoading ? null : _hapusPerangkat,
            )
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!_canEdit)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange.withOpacity(0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.orange, size: 20),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "Perangkat sedang dalam proses perbaikan, data tidak dapat diubah.",
                              style: TextStyle(color: Colors.orange, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  
                  _buildLabel("Foto Perangkat"),
                  Center(
                    child: GestureDetector(
                      onTap: _canEdit ? _pickImage : null,
                      child: Container(
                        height: 180,
                        width: 180,
                        decoration: BoxDecoration(
                          color: Colors.white10,
                          borderRadius: BorderRadius.circular(24),
                          image: _imageBytes != null
                              ? DecorationImage(image: MemoryImage(_imageBytes!), fit: BoxFit.cover)
                              : (_networkImageUrl != null
                                  ? DecorationImage(
                                      image: NetworkImage(_networkImageUrl!),
                                      fit: BoxFit.cover)
                                  : null),
                        ),
                        child: (_imageBytes == null && _networkImageUrl == null)
                            ? const Icon(Icons.add_a_photo_outlined, size: 50, color: Colors.grey)
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),

                  _buildLabel("Nama Perangkat"),
                  _buildTextField("Contoh: Laptop Kantor", controller: _namaController, enabled: _canEdit),

                  _buildLabel("Merek Perangkat"),
                  _buildTextField("Contoh: ASUS / Apple / Dell", controller: _merkController, enabled: _canEdit),

                  _buildLabel("Model Perangkat"),
                  _buildTextField("Contoh: ROG Zephyrus G14", controller: _modelController, enabled: _canEdit),

                  _buildLabel("Serial Number (S/N)"),
                  _buildTextField("Masukkan nomor seri perangkat", controller: _snController, enabled: _canEdit),

                  _buildLabel("Deskripsi / Spesifikasi"),
                  _buildTextField("Berikan detail spesifikasi perangkat...", maxLines: 4, controller: _deskripsiController, enabled: _canEdit),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),

          if (_canEdit)
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _simpanPerangkat,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2196F3),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          _isEditMode ? "Simpan Perubahan" : "Simpan",
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 16),
      child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
    );
  }

  Widget _buildTextField(String hint, {int maxLines = 1, TextEditingController? controller, bool enabled = true}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      enabled: enabled,
      style: TextStyle(color: enabled ? Colors.white : Colors.white38, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
        filled: true,
        fillColor: const Color(0xFF0D1B2E),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2196F3), width: 1.5),
        ),
      ),
    );
  }
}
