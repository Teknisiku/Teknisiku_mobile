import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:teknisiku/service/jasa_service.dart';

class TambahJasaPage extends StatefulWidget {
  final List<String> semuaIdCabang; 

  const TambahJasaPage({super.key, required this.semuaIdCabang});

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

  String _selectedStatus = 'aktif';
  Uint8List? _imageBytes;
  String? _imageName;
  bool _isSaving = false;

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

  Future<void> _handleSimpan() async {
    if (_namaController.text.isEmpty || _hargaController.text.isEmpty || _deskripsiController.text.isEmpty || _imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Mohon lengkapi data dan gambar!"), backgroundColor: Colors.orange));
      return;
    }

    setState(() => _isSaving = true);

    final success = await _jasaService.createKatalogJasaSemuaCabang(
      idCabangList: widget.semuaIdCabang,
      namaLayanan: _namaController.text.trim(),
      estimasiHarga: _hargaController.text.trim(),
      deskripsi: _deskripsiController.text.trim(),
      statusJasa: _selectedStatus, 
      garansi: _garansiController.text.isEmpty ? "Tidak ada" : _garansiController.text.trim(),
      gambarBytes: _imageBytes!,
      gambarName: _imageName!,
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Jasa ditambahkan ke semua cabang!"), backgroundColor: Colors.green));
        Navigator.pop(context, true); 
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal menambahkan. Coba lagi."), backgroundColor: Colors.redAccent));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF041023);
    const Color fieldBg = Color(0xFF14253A);
    const Color accentOrange = Color(0xFFF37B1D);

    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(backgroundColor: primaryBg, iconTheme: const IconThemeData(color: Colors.white)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Tambah Jasa Baru", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),

              // INFO BANNER SEMUA CABANG
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: accentOrange.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: accentOrange.withOpacity(0.4))),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: accentOrange, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Jasa ini akan ditambahkan ke SEMUA cabang Anda (${widget.semuaIdCabang.length} cabang).', style: const TextStyle(color: accentOrange, fontSize: 12)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              _buildLabel("Nama Layanan"),
              _buildTextField(_namaController, "Masukkan nama..."),

              _buildLabel("Deskripsi"),
              _buildTextField(_deskripsiController, "Masukkan deskripsi...", maxLines: 3),

              _buildLabel("Estimasi Harga"),
              _buildTextField(_hargaController, "Masukkan nominal harga...", keyboardType: TextInputType.number),

              _buildLabel("Garansi"),
              _buildTextField(_garansiController, "Contoh: 30 Hari"),

              _buildLabel("Status Jasa"),
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: fieldBg, borderRadius: BorderRadius.circular(12)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedStatus,
                    dropdownColor: fieldBg,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(value: 'aktif', child: Text('Aktif', style: TextStyle(color: Colors.white))),
                      DropdownMenuItem(value: 'nonaktif', child: Text('Nonaktif', style: TextStyle(color: Colors.white))),
                    ],
                    onChanged: (val) => setState(() => _selectedStatus = val!),
                  ),
                ),
              ),

              _buildLabel("Gambar Jasa"),
              InkWell(
                onTap: _pickImage,
                child: Container(
                  height: 160, width: double.infinity,
                  decoration: BoxDecoration(color: fieldBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
                  child: _imageBytes == null
                      ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_photo_alternate, color: Colors.white24, size: 40), Text("Ketuk untuk upload", style: TextStyle(color: Colors.white24, fontSize: 13))])
                      : ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(_imageBytes!, fit: BoxFit.cover)),
                ),
              ),
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity, height: 55,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleSimpan,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E6AFB), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: _isSaving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Simpan ke Semua Cabang", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Padding(padding: const EdgeInsets.only(bottom: 8, left: 4), child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)));
  Widget _buildTextField(TextEditingController controller, String hint, {int maxLines = 1, TextInputType? keyboardType}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(color: const Color(0xFF14253A), borderRadius: BorderRadius.circular(12)),
      child: TextField(controller: controller, maxLines: maxLines, keyboardType: keyboardType, style: const TextStyle(color: Colors.white, fontSize: 14), decoration: InputDecoration(hintText: hint, hintStyle: const TextStyle(color: Colors.white24, fontSize: 13), border: InputBorder.none, contentPadding: const EdgeInsets.all(16))),
    );
  }
}