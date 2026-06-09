import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:teknisiku/service/jasa_service.dart';

class TambahJasaPage extends StatefulWidget {
  final List<dynamic> cabangList; // Menerima daftar cabang dari JasaPage

  const TambahJasaPage({super.key, required this.cabangList});

  @override
  State<TambahJasaPage> createState() => _TambahJasaPageState();
}

class _TambahJasaPageState extends State<TambahJasaPage> {
  final JasaService _jasaService = JasaService();
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _deskripsiController = TextEditingController();
  final TextEditingController _hargaController = TextEditingController();
  final TextEditingController _garansiController = TextEditingController();

  String? _selectedCabangId;
  String _statusJasa = "aktif"; // Default status
  Uint8List? _imageBytes;
  String? _imageName;
  bool _isSaving = false;

  // Fungsi untuk mengambil gambar dari galeri
// ... (pickImage tetap)
  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _imageBytes = bytes;
        _imageName = pickedFile.name;
      });
    }
  }

  // Fungsi saat tombol "Simpan" ditekan
  Future<void> _handleSimpan() async {
    // Validasi form kosong
    if (_namaController.text.isEmpty ||
        _hargaController.text.isEmpty ||
        _deskripsiController.text.isEmpty ||
        _selectedCabangId == null ||
        _imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Mohon lengkapi semua data dan gambar!"), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isSaving = true);
    bool anyError = false;

    if (_selectedCabangId == "all") {
      // Jika pilih semua cabang, looping untuk setiap cabang
      for (var branch in widget.cabangList) {
        final success = await _jasaService.createKatalogJasa(
          idCabang: branch['id_cabang'].toString(),
          namaLayanan: _namaController.text.trim(),
          estimasiHarga: _hargaController.text.trim(),
          deskripsi: _deskripsiController.text.trim(),
          statusJasa: _statusJasa,
          garansi: _garansiController.text.isEmpty ? "Tidak ada" : _garansiController.text.trim(),
          gambarBytes: _imageBytes!,
          gambarName: _imageName!,
        );
        if (success == null) anyError = true;
      }
    } else {
      // Simpan hanya ke satu cabang pilihan
      final success = await _jasaService.createKatalogJasa(
        idCabang: _selectedCabangId!,
        namaLayanan: _namaController.text.trim(),
        estimasiHarga: _hargaController.text.trim(),
        deskripsi: _deskripsiController.text.trim(),
        statusJasa: _statusJasa,
        garansi: _garansiController.text.isEmpty ? "Tidak ada" : _garansiController.text.trim(),
        gambarBytes: _imageBytes!,
        gambarName: _imageName!,
      );
      if (success == null) anyError = true;
    }

    if (mounted) {
      setState(() => _isSaving = false);
      if (!anyError) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Jasa berhasil ditambahkan!"), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true); 
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Terjadi kesalahan saat menyimpan data. Coba lagi."), backgroundColor: Colors.redAccent),
        );
      }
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

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF041023);
    const Color fieldBg = Color(0xFF14253A);
    const Color accentBlue = Color(0xFF1E6AFB);

    return Scaffold(
      backgroundColor: primaryBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. HEADER (TOMBOL BACK & JUDUL)
              Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white24),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Text(
                    "Tambah Jasa", 
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // 2. PILIH CABANG
              _buildLabel("Pilih Cabang Jasa"),
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: fieldBg, borderRadius: BorderRadius.circular(12)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCabangId,
                    dropdownColor: fieldBg,
                    isExpanded: true,
                    hint: const Text("Pilih cabang lokasi jasa...", style: TextStyle(color: Colors.white24, fontSize: 13)),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white54),
                    items: [
                      const DropdownMenuItem(
                        value: "all",
                        child: Text("Semua Cabang", style: TextStyle(color: Colors.orangeAccent, fontSize: 14, fontWeight: FontWeight.bold)),
                      ),
                      ...widget.cabangList.map((branch) {
                        return DropdownMenuItem(
                          value: branch['id_cabang'].toString(),
                          child: Text(branch['nama_cabang'] ?? "Cabang", style: const TextStyle(color: Colors.white, fontSize: 14)),
                        );
                      }).toList(),
                    ],
                    onChanged: (val) => setState(() => _selectedCabangId = val),
                  ),
                ),
              ),

              // 3. INPUT NAMA JASA
              _buildLabel("Nama Jasa Servis / Layanan"),
              _buildTextField(_namaController, "Masukkan nama layanan atau jasa servis"),

              // 4. INPUT DESKRIPSI
              _buildLabel("Deskripsi Jasa Servis / Layanan"),
              _buildTextField(_deskripsiController, "Masukkan deskripsi layanan...", maxLines: 3),

              // 5. INPUT HARGA
              _buildLabel("Harga Jasa Servis / Layanan"),
              _buildTextField(_hargaController, "Masukkan nominal harga...", keyboardType: TextInputType.number),

              // 6. INPUT GARANSI
              _buildLabel("Garansi Layanan"),
              _buildTextField(_garansiController, "Contoh: 30 Hari (Boleh dikosongkan)"),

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

              // 7. UPLOAD GAMBAR
              _buildLabel("Gambar Jasa / Ilustrasi"),
              InkWell(
                onTap: _pickImage,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  height: 160,
                  decoration: BoxDecoration(
                    color: fieldBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: _imageBytes == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate_rounded, color: Colors.white24, size: 40),
                            SizedBox(height: 8),
                            Text("Ketuk untuk upload gambar", style: TextStyle(color: Colors.white24, fontSize: 13)),
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(_imageBytes!, fit: BoxFit.cover),
                        ),
                ),
              ),
              const SizedBox(height: 40),

              // 8. TOMBOL SIMPAN
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleSimpan,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 24, height: 24, 
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                        )
                      : const Text("Simpan", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // Widget bantuan untuk Label
  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        text, 
        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
      ),
    );
  }

  // Widget bantuan untuk TextField
  Widget _buildTextField(TextEditingController controller, String hint, {int maxLines = 1, TextInputType? keyboardType}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF14253A), 
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }
}