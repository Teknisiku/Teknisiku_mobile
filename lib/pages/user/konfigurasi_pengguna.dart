import 'package:flutter/material.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/konfigurasi_pengguna_service.dart';

class KonfigurasiPenggunaPage extends StatefulWidget {
  const KonfigurasiPenggunaPage({super.key});

  @override
  State<KonfigurasiPenggunaPage> createState() =>
      _KonfigurasiPenggunaPageState();
}

class _KonfigurasiPenggunaPageState
    extends State<KonfigurasiPenggunaPage> {
  final KonfigurasiPenggunaService _service =
      KonfigurasiPenggunaService();

  final TextEditingController _namaController =
      TextEditingController();

  @override
  void initState() {
    super.initState();

    _namaController.text =
        AuthService.currentUserProfile?['nama'] ?? '';
  }

  Future<void> _simpan() async {
    bool berhasil =
        await _service.updateNama(_namaController.text);

    if (berhasil) {
      AuthService.currentUserProfile?['nama'] =
          _namaController.text;

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Nama berhasil diperbarui"),
        ),
      );

      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Gagal memperbarui nama"),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          "Konfigurasi Akun",
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _namaController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: "Nama Panggilan",
                labelStyle:
                    const TextStyle(color: Colors.white70),
                filled: true,
                fillColor: const Color(0xFF102A43),
                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _simpan,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      const Color(0xFF3B82F6),
                ),
                child: const Text(
                  "Simpan",
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}