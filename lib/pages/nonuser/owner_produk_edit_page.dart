import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:teknisiku/models/katalog_produk_model.dart';
import 'package:teknisiku/service/katalog_produk_service.dart';
import 'package:teknisiku/utils/file_helper.dart';

class OwnerProdukEditPage extends StatefulWidget {
  final KatalogProdukService service;
  final String idCabang;
  final List<String> semuaIdCabang; // ← semua cabang owner
  final KatalogProdukModel? produk;

  const OwnerProdukEditPage({
    super.key,
    required this.service,
    required this.idCabang,
    required this.semuaIdCabang,
    this.produk,
  });

  @override
  State<OwnerProdukEditPage> createState() => _OwnerProdukEditPageState();
}

class _OwnerProdukEditPageState extends State<OwnerProdukEditPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nama;
  late TextEditingController _deskripsi;
  late TextEditingController _harga;
  late TextEditingController _stok;
  late TextEditingController _garansi;
  String _status = 'aktif';
  bool _loading = false;

  // Mengubah ke tipe List untuk menampung maks 5 gambar
  final List<Uint8List> _gambarBytesList = [];
  final List<String> _gambarExtList = [];
  
  // Untuk menyimpan URL gambar lama saat mode edit (jika ada)
  List<String> _gambarLamaUrlList = [];

  bool get _isEdit => widget.produk != null;

  @override
  void initState() {
    super.initState();
    final p = widget.produk;
    _nama = TextEditingController(text: p?.namaProduk ?? '');
    _deskripsi = TextEditingController(text: p?.deskripsi ?? '');
    _harga = TextEditingController(
        text: p != null ? p.estimasiHarga.toInt().toString() : '');
    _stok = TextEditingController(text: p?.stok.toString() ?? '');
    _garansi = TextEditingController(text: p?.garansi ?? '');
    
    if (p != null) {
      _status = p.statusProduk.toLowerCase() == 'aktif' ? 'aktif' : 'nonaktif';
      // Masukkan gambar utama saat ini sebagai list gambar lama jika ada
      if (p.gambar.isNotEmpty) {
        _gambarLamaUrlList = [p.gambar];
      }
    }
  }

  @override
  void dispose() {
    _nama.dispose();
    _deskripsi.dispose();
    _harga.dispose();
    _stok.dispose();
    _garansi.dispose();
    super.dispose();
  }

  // Fungsi untuk mengambil multi-image dari galeri (Maksimal 5)
  Future<void> _pickImages() async {
    final sisaSlot = 5 - (_gambarBytesList.length + _gambarLamaUrlList.length);
    if (sisaSlot <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Maksimal gambar sudah tercapai (5 gambar)'),
        backgroundColor: Colors.amber,
      ));
      return;
    }

    final pickedList = await FileHelper.pickMultiImageWithValidation(context);
    
    if (pickedList.isNotEmpty) {
      // Potong list jika user memilih melebihi sisa slot yang tersedia
      final yangDiambil = pickedList.take(sisaSlot);
      
      for (var picked in yangDiambil) {
        final bytes = await picked.readAsBytes();
        final ext = picked.name.split('.').last;
        _gambarBytesList.add(bytes);
        _gambarExtList.add(ext);
      }

      if (!mounted) return;
      setState(() {});
    }
  }

  // Menghapus gambar baru yang baru saja dipilih di list
  void _hapusGambarBaru(int index) {
    setState(() {
      _gambarBytesList.removeAt(index);
      _gambarExtList.removeAt(index);
    });
  }

  // Menghapus gambar lama (untuk mode edit)
  void _hapusGambarLama(int index) {
    setState(() {
      _gambarLamaUrlList.removeAt(index);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    // Validasi minimal harus ada 1 gambar (baik gambar lama atau gambar baru)
    if (_gambarBytesList.isEmpty && _gambarLamaUrlList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Wajib menyertakan minimal 1 gambar produk'),
        backgroundColor: Colors.redAccent,
      ));
      return;
    }

    setState(() => _loading = true);

    bool ok;
    try {
      if (!_isEdit) {
        // Tambah ke SEMUA cabang (Kirim list data gambar ke service)
        ok = await widget.service.tambahProdukSemuaCabang(
          idCabangList: widget.semuaIdCabang,
          namaProduk: _nama.text,
          deskripsi: _deskripsi.text,
          estimasiHarga: double.parse(_harga.text),
          stok: int.parse(_stok.text),
          statusProduk: _status,
          garansi: _garansi.text,
          gambarBytesList: _gambarBytesList, 
          gambarExtList: _gambarExtList,     
        );
      } else {
        // Update di SEMUA cabang (Kirim list data gambar baru beserta sisa gambar lama)
        ok = await widget.service.updateProdukSemuaCabang(
          idProdukUtama: widget.produk!.idKatalogProduk,
          idCabangList: widget.semuaIdCabang,
          namaProdukLama: widget.produk!.namaProduk,
          namaProduk: _nama.text,
          deskripsi: _deskripsi.text,
          estimasiHarga: double.parse(_harga.text),
          statusProduk: _status,
          garansi: _garansi.text,
          gambarBytesList: _gambarBytesList,
          gambarExtList: _gambarExtList,
          gambarLamaTetapList: _gambarLamaUrlList, 
        );
      }
    } catch (e) {
      ok = false;
      print('ERROR _submit: $e');
    }

    if (!mounted) return;
    setState(() => _loading = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isEdit
            ? 'Produk berhasil diperbarui di semua cabang'
            : 'Produk berhasil ditambahkan ke semua cabang'),
        backgroundColor: Colors.green,
      ));
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menyimpan produk. Coba lagi.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  InputDecoration _inputDeco(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white54),
        filled: true,
        fillColor: const Color(0xFF1A2236),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: Color(0xFFE8A020), width: 1.5),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final totalGambar = _gambarBytesList.length + _gambarLamaUrlList.length;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E1A),
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF1A2236),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.arrow_back_ios_new,
                color: Colors.white, size: 18),
          ),
        ),
        title: Text(
          _isEdit ? 'Edit Produk' : 'Tambah Produk Baru',
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info banner semua cabang
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8A020).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: const Color(0xFFE8A020).withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: Color(0xFFE8A020), size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _isEdit
                            ? 'Perubahan akan diterapkan ke semua cabang (${widget.semuaIdCabang.length} cabang). Stok tidak berubah.'
                            : 'Produk akan ditambahkan ke semua cabang (${widget.semuaIdCabang.length} cabang) dengan stok awal yang sama.',
                        style: const TextStyle(
                            color: Color(0xFFE8A020), fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Bagian Upload Multi-Image (Maksimal 5)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Gambar Produk * (Maksimal 5)',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  Text(
                    '$totalGambar / 5',
                    style: const TextStyle(color: Color(0xFFE8A020), fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              
              // Horizontal Preview Gallery
              SizedBox(
                height: 110,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    // Tombol Tambah Gambar (Muncul jika total gambar belum sampai 5)
                    if (totalGambar < 5)
                      GestureDetector(
                        onTap: _pickImages,
                        child: Container(
                          width: 100,
                          margin: const EdgeInsets.only(right: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A2236),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate,
                                  color: Colors.white38, size: 32),
                              SizedBox(height: 4),
                              Text('Tambah',
                                  style: TextStyle(color: Colors.white38, fontSize: 11)),
                            ],
                          ),
                        ),
                      ),

                    // 1. Render Gambar Lama (Dari Database) jika Mode Edit
                    ...List.generate(_gambarLamaUrlList.length, (index) {
                      return Container(
                        width: 100,
                        margin: const EdgeInsets.only(right: 10),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                _gambarLamaUrlList[index],
                                width: 100,
                                height: 110,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: const Color(0xFF1A2236),
                                  child: const Icon(Icons.broken_image, color: Colors.white24),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => _hapusGambarLama(index),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close, color: Colors.white, size: 14),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),

                    // 2. Render Gambar Baru yang baru dipilih dari Image Picker
                    ...List.generate(_gambarBytesList.length, (index) {
                      return Container(
                        width: 100,
                        margin: const EdgeInsets.only(right: 10),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.memory(
                                _gambarBytesList[index],
                                width: 100,
                                height: 110,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => _hapusGambarBaru(index),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close, color: Colors.white, size: 14),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              const Text('Nama Produk *',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nama,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDeco('Nama Produk'),
                validator: (v) =>
                    v!.isEmpty ? 'Nama produk wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              const Text('Deskripsi *',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _deskripsi,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDeco('Deskripsi'),
                maxLines: 4,
                validator: (v) =>
                    v!.isEmpty ? 'Deskripsi wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              const Text('Estimasi Harga *',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _harga,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDeco('Estimasi Harga'),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) =>
                    v!.isEmpty ? 'Harga wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              // Stok hanya ditampilkan saat tambah baru
              if (!_isEdit) ...[
                const Text('Stok Awal *',
                    style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _stok,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDeco('Stok Awal (sama untuk semua cabang)'),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) =>
                      v!.isEmpty ? 'Stok wajib diisi' : null,
                ),
                const SizedBox(height: 16),
              ],

              const Text('Garansi *',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _garansi,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDeco('Garansi (contoh: 1 Bulan)'),
                validator: (v) =>
                    v!.isEmpty ? 'Garansi wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              const Text('Status Produk *',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A2236),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _status,
                    dropdownColor: const Color(0xFF1A2236),
                    isExpanded: true,
                    items: ['aktif', 'nonaktif'].map((s) {
                      return DropdownMenuItem(
                        value: s,
                        child: Text(
                          s == 'aktif' ? 'Aktif' : 'Nonaktif',
                          style: const TextStyle(color: Colors.white),
                        ),
                      );
                    }).toList(),
                    onChanged: (v) => setState(() => _status = v!),
                  ),
                ),
              ),
              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE8A020),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          _isEdit
                              ? 'Simpan Perubahan ke Semua Cabang'
                              : 'Tambah ke Semua Cabang',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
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
}