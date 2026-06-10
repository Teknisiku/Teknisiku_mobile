import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http; // 👈 Ditambahkan untuk mendownload gambar lama
import 'package:teknisiku/models/katalog_produk_model.dart';
import 'package:teknisiku/service/katalog_produk_service.dart';

class OwnerProdukEditPage extends StatefulWidget {
  final KatalogProdukService service;
  final String idCabang;
  final KatalogProdukModel? produk; // null = tambah baru

  const OwnerProdukEditPage({
    super.key,
    required this.service,
    required this.idCabang,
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

  Uint8List? _gambarBytes;
  String? _gambarExt;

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

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _gambarBytes = bytes;
        _gambarExt = picked.name.split('.').last;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    bool ok;
    try {
      if (!_isEdit) {
        ok = await widget.service.tambahProduk(
          idCabang: widget.idCabang,
          namaProduk: _nama.text,
          deskripsi: _deskripsi.text,
          estimasiHarga: double.parse(_harga.text),
          stok: int.parse(_stok.text),
          statusProduk: _status,
          garansi: _garansi.text,
          gambarBytes: _gambarBytes,
          gambarExt: _gambarExt,
        );
      } else {
        // 👉 SOLUSI VALIDASI BACKEND: Jika sedang edit & user tidak memilih gambar baru, 
        // kita download gambar lama untuk dikirim ulang karena backend mewajibkannya (required).
        Uint8List? finalGambarBytes = _gambarBytes;
        String? finalGambarExt = _gambarExt;

        if (finalGambarBytes == null && widget.produk!.gambar.isNotEmpty) {
          try {
            final response = await http.get(Uri.parse(widget.produk!.gambar));
            if (response.statusCode == 200) {
              finalGambarBytes = response.bodyBytes;
              finalGambarExt = widget.produk!.gambar.split('.').last.split('?').first;
            }
          } catch (e) {
            print("DEBUG: Gagal mendownload gambar lama, mencoba kirim apa adanya: $e");
          }
        }

        ok = await widget.service.updateProduk(
          id: widget.produk!.idKatalogProduk,
          namaProduk: _nama.text,
          deskripsi: _deskripsi.text,
          estimasiHarga: double.parse(_harga.text),
          stok: int.parse(_stok.text),
          statusProduk: _status,
          garansi: _garansi.text,
          gambarBytes: finalGambarBytes, // 👈 Menggunakan file gambar yang sudah dipastikan terisi
          gambarExt: finalGambarExt,
        );
      }
    } catch (e) {
      ok = false;
      print("ERROR _submit: $e");
    }

    if (!mounted) return;
    setState(() => _loading = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isEdit
            ? 'Produk berhasil diperbarui'
            : 'Produk berhasil ditambahkan'),
        backgroundColor: Colors.green,
      ));
      Navigator.pop(context, true); // true = berhasil, trigger refresh
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menyimpan produk. Coba lagi.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  String _formatHargaPreview(String raw) {
    final number = int.tryParse(raw);
    if (number == null) return raw;
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(number);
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
          borderSide: const BorderSide(color: Color(0xFFE8A020), width: 1.5),
        ),
      );

  @override
  Widget build(BuildContext context) {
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
              // Label gambar
              const Text(
                'Ganti Gambar (Biarkan jika tidak ingin diubah)',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 10),

              // Gambar picker
              // Perbaikan visual: Tetap tampilkan gambar lama meskipun belum memilih gambar baru
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A2236),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: _gambarBytes != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(_gambarBytes!, fit: BoxFit.cover),
                        )
                      : (_isEdit && widget.produk!.gambar.isNotEmpty)
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                widget.produk!.gambar,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(Icons.broken_image,
                                      color: Colors.white24, size: 40),
                                ),
                              ),
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_photo_alternate,
                                    color: Colors.white38, size: 40),
                                SizedBox(height: 8),
                                Text('Pilih Gambar',
                                    style: TextStyle(color: Colors.white38)),
                              ],
                            ),
                ),
              ),
              const SizedBox(height: 20),

              // Nama Produk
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

              // Deskripsi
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

              // Estimasi Harga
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

              // Stok
              const Text('Stok *',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _stok,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDeco('Stok'),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) =>
                    v!.isEmpty ? 'Stok wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              // Garansi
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

              // Status Produk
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

              // Tombol simpan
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
                          _isEdit ? 'Simpan Perubahan' : 'Tambah Produk Baru',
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