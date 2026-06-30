import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:teknisiku/service/perangkat_service.dart';
import 'package:teknisiku/utils/file_helper.dart';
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Text(
                  "Pilih Sumber Foto",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              const Divider(color: Colors.white10, height: 1),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: Color(0xFF1E6AFB)),
                title: const Text("Galeri Foto", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? pickedFile = await FileHelper.pickImageWithValidation(context, ImageSource.gallery);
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
                leading: const Icon(Icons.camera_alt_rounded, color: Color(0xFFFF8C00)),
                title: const Text("Kamera", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? pickedFile = await FileHelper.pickImageWithValidation(context, ImageSource.camera);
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
                  leading: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                  title: const Text("Hapus Foto", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w500)),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _imageBytes = null;
                      _networkImageUrl = null;
                      _imageDeleted = true; 
                    });
                  },
                ),
              const SizedBox(height: 10),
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
        const SnackBar(content: Text("Nama, Merek, dan Model wajib diisi")),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Hapus Perangkat", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text("Apakah Anda yakin ingin menghapus perangkat ini?",
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Batal", style: TextStyle(color: Colors.grey))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Hapus", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))),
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
        title: Text(
          _isEditMode ? 'Detail Perangkat' : 'Tambah Perangkat',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: false,
        actions: [
          if (_isEditMode && _canEdit)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 24),
                onPressed: _isLoading ? null : _hapusPerangkat,
              ),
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
                  const SizedBox(height: 16),
                  if (!_canEdit)
                    Container(
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.orange.withOpacity(0.2)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline_rounded, color: Color(0xFFFF9E22), size: 22),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Perangkat sedang dalam proses perbaikan, data tidak dapat diubah.",
                              style: TextStyle(color: Color(0xFFFF9E22), fontSize: 12, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  
                  _buildLabel("Foto Perangkat"),
                  const SizedBox(height: 8),
                  Center(
                    child: GestureDetector(
                      onTap: _canEdit ? _pickImage : null,
                      child: Stack(
                        children: [
                          CustomPaint(
                            painter: DashedBorderPainter(
                              color: const Color(0xFF1E6AFB).withOpacity(0.3),
                              borderRadius: 24,
                              strokeWidth: 1.5,
                            ),
                            child: Container(
                              height: 180,
                              width: 180,
                              decoration: BoxDecoration(
                                color: const Color(0xFF0A192F),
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
                                  ? Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.add_a_photo_outlined,
                                          size: 40,
                                          color: const Color(0xFFFF8C00).withOpacity(0.8),
                                        ),
                                        const SizedBox(height: 10),
                                        const Text(
                                          "Unggah Foto",
                                          style: TextStyle(
                                            color: Colors.white54,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    )
                                  : null,
                            ),
                          ),
                          if (_canEdit && (_imageBytes != null || _networkImageUrl != null))
                            Positioned(
                              bottom: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E6AFB),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0xFF020C1B), width: 2),
                                ),
                                child: const Icon(
                                  Icons.edit_rounded,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  _buildLabel("Nama Perangkat"),
                  _buildTextField(
                    "Contoh: Laptop Kantor",
                    controller: _namaController,
                    enabled: _canEdit,
                    icon: Icons.devices_rounded,
                  ),

                  _buildLabel("Merek Perangkat"),
                  _buildTextField(
                    "Contoh: ASUS / Apple / Dell",
                    controller: _merkController,
                    enabled: _canEdit,
                    icon: Icons.branding_watermark_rounded,
                  ),

                  _buildLabel("Model Perangkat"),
                  _buildTextField(
                    "Contoh: ROG Zephyrus G14",
                    controller: _modelController,
                    enabled: _canEdit,
                    icon: Icons.model_training_rounded,
                  ),

                  _buildLabel("Serial Number (S/N)"),
                  _buildTextField(
                    "Masukkan nomor seri perangkat",
                    controller: _snController,
                    enabled: _canEdit,
                    icon: Icons.qr_code_rounded,
                  ),

                  _buildLabel("Deskripsi / Spesifikasi"),
                  _buildTextField(
                    "Berikan detail spesifikasi perangkat...",
                    maxLines: 4,
                    controller: _deskripsiController,
                    enabled: _canEdit,
                    icon: Icons.description_rounded,
                  ),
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
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _simpanPerangkat,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E6AFB),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          _isEditMode ? "Simpan Perubahan" : "Simpan Perangkat",
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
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
      padding: const EdgeInsets.only(bottom: 8, top: 18),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildTextField(
    String hint, {
    int maxLines = 1,
    TextEditingController? controller,
    bool enabled = true,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      enabled: enabled,
      style: TextStyle(color: enabled ? Colors.white : Colors.white38, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
        prefixIcon: Icon(icon, color: const Color(0xFFFF8C00).withOpacity(0.7), size: 18),
        filled: true,
        fillColor: const Color(0xFF0A192F),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.white10),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.white10),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF1E6AFB), width: 1.5),
        ),
      ),
    );
  }
}

class DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;
  final double dash;
  final double borderRadius;

  DashedBorderPainter({
    required this.color,
    this.strokeWidth = 1.5,
    this.gap = 4.0,
    this.dash = 6.0,
    this.borderRadius = 16.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final RRect rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(borderRadius),
    );

    final Path path = Path()..addRRect(rrect);
    final Path dashPath = Path();

    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        dashPath.addPath(
          metric.extractPath(distance, distance + dash),
          Offset.zero,
        );
        distance += dash + gap;
      }
    }
    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(covariant DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.gap != gap ||
        oldDelegate.dash != dash ||
        oldDelegate.borderRadius != borderRadius;
  }
}

