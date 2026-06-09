import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:teknisiku/service/jasa_service.dart';

class EditJasaPage extends StatefulWidget {
  final Map<String, dynamic> jasaData; // Data jasa yang mau diedit
  final List<dynamic> cabangList; // Daftar cabang untuk dropdown

  const EditJasaPage({super.key, required this.jasaData, required this.cabangList});

  @override
  State<EditJasaPage> createState() => _EditJasaPageState();
}

class _EditJasaPageState extends State<EditJasaPage> {
  final JasaService _jasaService = JasaService();
  final ImagePicker _picker = ImagePicker();

  late TextEditingController _namaController;
  late TextEditingController _deskripsiController;
  late TextEditingController _hargaController;
  late TextEditingController _garansiController;

  String? _selectedCabangId;
  String _statusJasa = "aktif"; // Status Jasa
  String? _existingImageUrl; // Untuk menampilkan gambar yang sudah ada
  Uint8List? _newImageBytes; // Jika user memilih gambar baru
  String? _newImageName;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Isi otomatis kolom dengan data yang sudah ada
    _namaController = TextEditingController(text: widget.jasaData['nama_layanan'] ?? '');
    _deskripsiController = TextEditingController(text: widget.jasaData['deskripsi'] ?? '');
    _hargaController = TextEditingController(text: (widget.jasaData['estimasi_harga'] ?? '').toString());
    _garansiController = TextEditingController(text: widget.jasaData['garansi'] ?? '');
    
    _statusJasa = widget.jasaData['status_jasa'] ?? 'aktif';
    _existingImageUrl = widget.jasaData['gambar'];
    
    // Set default dropdown cabang
    final String cabangId = (widget.jasaData['id_cabang'] ?? '').toString();
    // Pastikan cabangId ada di dalam list cabangList
    final bool branchExists = widget.cabangList.any((b) => b['id_cabang'].toString() == cabangId);
    if (branchExists) {
      _selectedCabangId = cabangId;
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _deskripsiController.dispose();
    _hargaController.dispose();
    _garansiController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _newImageBytes = bytes;
        _newImageName = pickedFile.name;
      });
    }
  }

  Future<void> _handleUpdate() async {
    if (_namaController.text.isEmpty || _hargaController.text.isEmpty || _selectedCabangId == null) {
      _showSnackBar("Nama, Harga, dan Cabang wajib diisi", Colors.orange);
      return;
    }

    setState(() => _isSaving = true);

    final success = await _jasaService.updateKatalogJasa(
      idKatalogJasa: widget.jasaData['id_katalog_jasa'].toString(),
      idCabang: _selectedCabangId!,
      namaLayanan: _namaController.text.trim(),
      estimasiHarga: _hargaController.text.trim(),
      deskripsi: _deskripsiController.text.trim(),
      statusJasa: _statusJasa, // Gunakan status dari dropdown
      garansi: _garansiController.text.isEmpty ? "Tidak ada" : _garansiController.text.trim(),
      // Hanya kirim data gambar jika user memilih gambar baru
      gambarBytes: _newImageBytes,
      gambarName: _newImageName,
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (success != null) {
        _showSnackBar("Jasa berhasil diperbarui", Colors.green);
        Navigator.pop(context, true); // Kembali dengan hasil true untuk refresh
      } else {
        _showSnackBar("Gagal memperbarui jasa", Colors.redAccent);
      }
    }
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF041023);
    const Color fieldBg = Color(0xFF14253A);
    const Color accentBlue = Color(0xFF1E6AFB);

    return Scaffold(
      backgroundColor: primaryBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HEADER
              Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white24),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Text("Edit Jasa", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 40),

              // NAMA JASA
              _buildLabel("Nama Jasa Servis / Layanan"),
              _buildTextField(_namaController, "Masukkan nama layanan atau jasa servis"),

              // DESKRIPSI
              _buildLabel("Deskripsi Jasa Servis / Layanan"),
              _buildTextField(_deskripsiController, "Masukkan deskripsi layanan...", maxLines: 3),

              // HARGA
              _buildLabel("Harga Jasa Servis / Layanan"),
              _buildTextField(_hargaController, "Masukkan nominal harga (Contoh: 50000)", keyboardType: TextInputType.number),

              // GARANSI
              _buildLabel("Garansi"),
              _buildTextField(_garansiController, "Contoh: 30 Hari"),

              // STATUS JASA
              _buildLabel("Status Jasa"),
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: fieldBg, borderRadius: BorderRadius.circular(12)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _statusJasa,
                    dropdownColor: fieldBg,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white54),
                    items: const [
                      DropdownMenuItem(value: "aktif", child: Text("Aktif", style: TextStyle(color: Colors.white, fontSize: 14))),
                      DropdownMenuItem(value: "nonaktif", child: Text("Nonaktif", style: TextStyle(color: Colors.white, fontSize: 14))),
                    ],
                    onChanged: (val) => setState(() => _statusJasa = val!),
                  ),
                ),
              ),

              // PILIH CABANG (Optional, buat jaga-jaga kalau mau pindah cabang)
              _buildLabel("Pindah Cabang (Opsional)"),
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: fieldBg, borderRadius: BorderRadius.circular(12)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCabangId,
                    dropdownColor: fieldBg,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white54),
                    items: widget.cabangList.map((branch) {
                      return DropdownMenuItem(
                        value: branch['id_cabang'].toString(),
                        child: Text(branch['nama_cabang'], style: const TextStyle(color: Colors.white)),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedCabangId = val),
                  ),
                ),
              ),

              // GANTI GAMBAR
              _buildLabel("Ganti Gambar (Biarkan jika tidak ingin diubah)"),
              InkWell(
                onTap: _pickImage,
                child: Container(
                  width: double.infinity,
                  height: 150,
                  decoration: BoxDecoration(
                    color: fieldBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _newImageBytes != null
                        ? Image.memory(_newImageBytes!, fit: BoxFit.cover) // Gambar Baru
                        : (_existingImageUrl != null && _existingImageUrl!.isNotEmpty)
                            ? Image.network(_existingImageUrl!, fit: BoxFit.cover) // Gambar Lama dari DB
                            : const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_photo_alternate_rounded, color: Colors.white24, size: 40),
                                  SizedBox(height: 8),
                                  Text("Tambah Gambar Jasa", style: TextStyle(color: Colors.white24, fontSize: 12)),
                                ],
                              ),
                  ),
                ),
              ),
              const SizedBox(height: 40),

              // TOMBOL SIMPAN
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleUpdate,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isSaving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Simpan Perubahan", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(text, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, {int maxLines = 1, TextInputType? keyboardType}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(color: const Color(0xFF14253A), borderRadius: BorderRadius.circular(12)),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white24),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }
}