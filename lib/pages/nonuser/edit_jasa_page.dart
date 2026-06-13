import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:teknisiku/service/jasa_service.dart';

class EditJasaPage extends StatefulWidget {
  final Map<String, dynamic> jasaData;
  final List<String> semuaIdCabang;

  const EditJasaPage({super.key, required this.jasaData, required this.semuaIdCabang});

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
  late String _namaLayananLama;
  
  String _selectedStatus = 'aktif'; 
  String? _existingImageUrl;
  Uint8List? _newImageBytes;
  String? _newImageName;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _namaLayananLama = widget.jasaData['nama_layanan'] ?? '';
    _namaController = TextEditingController(text: _namaLayananLama);
    _deskripsiController = TextEditingController(text: widget.jasaData['deskripsi'] ?? '');
    _hargaController = TextEditingController(text: (widget.jasaData['estimasi_harga'] ?? '').toString());
    _garansiController = TextEditingController(text: widget.jasaData['garansi'] ?? '');

    _existingImageUrl = widget.jasaData['gambar'];
    _selectedStatus = (widget.jasaData['status_jasa'] ?? 'aktif').toString().toLowerCase();
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() { _newImageBytes = bytes; _newImageName = pickedFile.name; });
    }
  }

  Future<void> _handleUpdate() async {
    if (_namaController.text.isEmpty || _hargaController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Nama dan Harga wajib diisi"), backgroundColor: Colors.orange));
      return;
    }

    setState(() => _isSaving = true);

    final String idKatalogJasa = (widget.jasaData['id_katalog_jasa'] ?? widget.jasaData['id_jasa'] ?? widget.jasaData['id'] ?? '').toString();

    final success = await _jasaService.updateKatalogJasaSemuaCabang(
      idKatalogJasaUtama: idKatalogJasa,
      idCabangList: widget.semuaIdCabang,
      namaLayananLama: _namaLayananLama,
      namaLayanan: _namaController.text.trim(),
      estimasiHarga: _hargaController.text.trim(),
      deskripsi: _deskripsiController.text.trim(),
      statusJasa: _selectedStatus,
      garansi: _garansiController.text.isEmpty ? "Tidak ada" : _garansiController.text.trim(),
      gambarBytes: _newImageBytes,
      gambarName: _newImageName,
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Jasa diperbarui di semua cabang"), backgroundColor: Colors.green));
        Navigator.pop(context, true); 
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal memperbarui jasa"), backgroundColor: Colors.redAccent));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color fieldBg = Color(0xFF14253A);
    const Color accentOrange = Color(0xFFF37B1D);

    return Scaffold(
      backgroundColor: const Color(0xFF041023),
      appBar: AppBar(
        // TULISAN PINDAH KE SINI AGAR TETAP DI ATAS SAAT DI-SCROLL
        title: const Text("Edit Jasa", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF041023), 
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0, // Opsional: menghilangkan bayangan garis bawah appbar agar menyatu
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: accentOrange.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: accentOrange.withOpacity(0.4))),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: accentOrange, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Perubahan akan diterapkan ke SEMUA cabang (${widget.semuaIdCabang.length} cabang).', style: const TextStyle(color: accentOrange, fontSize: 12))),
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
                    value: _selectedStatus, dropdownColor: fieldBg, isExpanded: true,
                    items: const [
                      DropdownMenuItem(value: 'aktif', child: Text('Aktif', style: TextStyle(color: Colors.white))),
                      DropdownMenuItem(value: 'nonaktif', child: Text('Nonaktif', style: TextStyle(color: Colors.white))),
                    ],
                    onChanged: (val) => setState(() => _selectedStatus = val!),
                  ),
                ),
              ),

              _buildLabel("Ganti Gambar (Opsional)"),
              InkWell(
                onTap: _pickImage,
                child: Container(
                  height: 150, width: double.infinity,
                  decoration: BoxDecoration(color: fieldBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _newImageBytes != null ? Image.memory(_newImageBytes!, fit: BoxFit.cover)
                        : (_existingImageUrl != null && _existingImageUrl!.isNotEmpty) ? Image.network(_existingImageUrl!, fit: BoxFit.cover)
                        : const Center(child: Icon(Icons.add_photo_alternate, color: Colors.white24, size: 40)),
                  ),
                ),
              ),
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity, height: 55,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleUpdate,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E6AFB), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: _isSaving ? const CircularProgressIndicator(color: Colors.white) : const Text("Simpan ke Semua Cabang", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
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