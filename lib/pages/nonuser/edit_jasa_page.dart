import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:teknisiku/service/jasa_service.dart';
import 'package:teknisiku/utils/file_helper.dart';

class EditJasaPage extends StatefulWidget {
  final Map<String, dynamic> jasaData;
  final List<String> semuaIdCabang;

  const EditJasaPage({super.key, required this.jasaData, required this.semuaIdCabang});

  @override
  State<EditJasaPage> createState() => _EditJasaPageState();
}

class _EditJasaPageState extends State<EditJasaPage> {
  final JasaService _jasaService = JasaService();
  final _formKey = GlobalKey<FormState>();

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

  @override
  void dispose() {
    _namaController.dispose();
    _deskripsiController.dispose();
    _hargaController.dispose();
    _garansiController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile = await FileHelper.pickImageWithValidation(context, ImageSource.gallery);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() { 
        _newImageBytes = bytes; 
        _newImageName = pickedFile.name; 
      });
    }
  }

  void _hapusGambarBaru() {
    setState(() {
      _newImageBytes = null;
      _newImageName = null;
    });
  }

  Future<void> _handleUpdate() async {
    if (!_formKey.currentState!.validate()) return;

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

  InputDecoration _inputDeco(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white54, fontSize: 13),
        filled: true,
        fillColor: const Color(0xFF1A2236),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE8A020), width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      );

  @override
  Widget build(BuildContext context) {
    const Color mainBg = Color(0xFF0A0E1A);
    const Color cardBg = Color(0xFF1A2236);
    const Color accentColor = Color(0xFFE8A020);

    return Scaffold(
      backgroundColor: mainBg,
      appBar: AppBar(
        backgroundColor: mainBg,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
          ),
        ),
        title: const Text("Edit Jasa", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: accentColor.withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: accentColor, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Perubahan akan diterapkan ke SEMUA cabang (${widget.semuaIdCabang.length} cabang).',
                        style: const TextStyle(color: accentColor, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              const Text('Gambar Jasa', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 10),

              // Single Image Picker / Preview
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    height: 160,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: _newImageBytes != null 
                            ? Image.memory(_newImageBytes!, width: double.infinity, height: 160, fit: BoxFit.cover)
                            : (_existingImageUrl != null && _existingImageUrl!.isNotEmpty)
                              ? Image.network(_existingImageUrl!, width: double.infinity, height: 160, fit: BoxFit.cover, 
                                  errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.broken_image, color: Colors.white24, size: 40)))
                              : const Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add_photo_alternate, color: Colors.white38, size: 40),
                                      SizedBox(height: 4),
                                      Text('Ketuk untuk ganti foto', style: TextStyle(color: Colors.white38, fontSize: 11)),
                                    ],
                                  ),
                                ),
                        ),
                        if (_newImageBytes != null)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: _hapusGambarBaru,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                child: const Icon(Icons.close, color: Colors.white, size: 16),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              const Text('Nama Layanan *', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _namaController,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDeco('Nama Layanan'),
                validator: (v) => v!.isEmpty ? 'Nama layanan wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              const Text('Deskripsi *', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _deskripsiController,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDeco('Deskripsi'),
                maxLines: 4,
                validator: (v) => v!.isEmpty ? 'Deskripsi wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              const Text('Estimasi Harga *', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _hargaController,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDeco('Estimasi Harga'),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) => v!.isEmpty ? 'Harga wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              const Text('Garansi *', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _garansiController,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDeco('Garansi (contoh: 30 Hari)'),
                validator: (v) => v!.isEmpty ? 'Garansi wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              const Text('Status Jasa *', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(12)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedStatus,
                    dropdownColor: cardBg,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(value: 'aktif', child: Text('Aktif', style: TextStyle(color: Colors.white))),
                      DropdownMenuItem(value: 'nonaktif', child: Text('Nonaktif', style: TextStyle(color: Colors.white))),
                    ],
                    onChanged: (val) => setState(() => _selectedStatus = val!),
                  ),
                ),
              ),
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _isSaving ? null : _handleUpdate,
                  child: _isSaving 
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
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
}