import 'package:flutter/material.dart';

class KonsultasiPage extends StatefulWidget {
  final String? idCabang;

  const KonsultasiPage({super.key, this.idCabang});

  @override
  State<KonsultasiPage> createState() => _KonsultasiPageState();
}

class _KonsultasiPageState extends State<KonsultasiPage> {
  // Controller & State Form
  final TextEditingController _deskripsiController = TextEditingController();
  String? _selectedPerangkat;
  String _jenisLayanan = 'regular'; // Default value: regular atau express

  // State Dummy untuk menampung banyak foto kerusakan yang dipilih
  final List<String> _listGambarKonsultasi = [];

  // Data Dummy untuk Dropdown Perangkat Saya
  final List<Map<String, String>> _dummyPerangkat = [
    {'id': 'p1', 'nama': 'ASUS TUF Gaming A15 (Laptop)'},
    {'id': 'p2', 'nama': 'iPhone 13 Pro (Smartphone)'},
    {'id': 'p3', 'nama': 'Epson L3210 (Printer)'},
  ];

  @override
  void dispose() {
    _deskripsiController.dispose();
    super.dispose();
  }

  // Fungsi simulasi tambah foto ke dalam list gambar_konsultasi
  void _tambahFotoDummy() {
    if (_listGambarKonsultasi.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Maksimal mengunggah 5 foto kerusakan")),
      );
      return;
    }
    setState(() {
      int index = _listGambarKonsultasi.length + 1;
      _listGambarKonsultasi.add("foto_kerusakan_$index.jpg");
    });
  }

  // Fungsi simulasi hapus foto dari list
  void _hapusFoto(int index) {
    setState(() {
      _listGambarKonsultasi.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);
    const Color secondaryBg = Color(0xFF0A192F);
    const Color accentBlue = Color(0xFF1E6AFB);
    const Color accentOrange = Color(0xFFFF8C00);

    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Form Konsultasi & Servis",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Mulai Konsultasi Anda",
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              "Jelaskan kendala perangkat Anda secara detail. Teknisi kami akan segera menganalisis kerusakan.",
              style: TextStyle(color: Colors.white60, fontSize: 14),
            ),
            const SizedBox(height: 32),

            // 1. INPUT: Pilih Perangkat Bermasalah
            const Text("Pilih Perangkat Saya", style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: secondaryBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedPerangkat,
                  hint: const Text("Pilih perangkat yang akan diservis", style: TextStyle(color: Colors.white24, fontSize: 14)),
                  dropdownColor: secondaryBg,
                  isExpanded: true,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white54),
                  items: _dummyPerangkat.map((device) {
                    return DropdownMenuItem<String>(
                      value: device['id'],
                      child: Text(device['nama']!, style: const TextStyle(color: Colors.white, fontSize: 14)),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedPerangkat = value;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 2. INPUT: Jenis Layanan (Regular / Express)
            const Text("Jenis Layanan Antrean", style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildLayananCard(
                    title: "Regular Service",
                    subtitle: "Estimasi 2-4 Hari kerja",
                    value: "regular",
                    icon: Icons.access_time_rounded,
                    activeColor: accentBlue,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildLayananCard(
                    title: "Express Service",
                    subtitle: "Selesai dalam 1 Hari",
                    value: "express",
                    icon: Icons.bolt_rounded,
                    activeColor: accentOrange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // 3. INPUT UPLOAD: Banyak Gambar Kerusakan (gambar_konsultasi)
            const Text("Foto Kerusakan Perangkat (Maks 5)", style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  // Tombol Utama pemicu tambah foto
                  InkWell(
                    onTap: _tambahFotoDummy,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: secondaryBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate_rounded, color: accentBlue, size: 28),
                          SizedBox(height: 4),
                          Text("Upload", style: TextStyle(color: Colors.white38, fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Render List Gambar yang berhasil ditambahkan
                  ...List.generate(_listGambarKonsultasi.length, (index) {
                    return Container(
                      margin: const EdgeInsets.only(right: 12),
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: secondaryBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: accentOrange.withOpacity(0.3)),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Icon(Icons.insert_drive_file_rounded, color: Colors.white24, size: 30),
                          Positioned(
                            bottom: 6,
                            left: 6,
                            right: 6,
                            child: Text(
                              _listGambarKonsultasi[index],
                              style: const TextStyle(color: Colors.white70, fontSize: 9),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // Tombol Delete Berkas
                          Positioned(
                            top: 2,
                            right: 2,
                            child: GestureDetector(
                              onTap: () => _hapusFoto(index),
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                padding: const EdgeInsets.all(2),
                                child: const Icon(Icons.close_rounded, color: Colors.redAccent, size: 14),
                              ),
                            ),
                          )
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 4. INPUT: Deskripsi Keluhan Konsultasi
            const Text("Deskripsi Kerusakan / Keluhan", style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
            const SizedBox(height: 10),
            TextField(
              controller: _deskripsiController,
              maxLines: 5,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: "Contoh: Laptop mati total setelah terkena cipratan air, indikator charger tidak menyala sama sekali...",
                hintStyle: const TextStyle(color: Colors.white24, fontSize: 13, height: 1.4),
                filled: true,
                fillColor: secondaryBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.white10),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.white10),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: accentBlue, width: 1.5),
                ),
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
            const SizedBox(height: 40),

            // TOMBOL AJUAN KONSULTASI
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  // Validasi Input Sederhana
                  if (_selectedPerangkat == null) {
                    _showSnackBar("Mohon pilih perangkat terlebih dahulu!", Colors.redAccent);
                    return;
                  }
                  if (_deskripsiController.text.trim().isEmpty) {
                    _showSnackBar("Deskripsi kerusakan tidak boleh kosong!", Colors.redAccent);
                    return;
                  }

                  // Simulasi Sukses Kirim Transaksi Konsultasi
                  _showSnackBar("Konsultasi berhasil diajukan! Menunggu tanggapan teknisi.", accentOrange);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text(
                  "Ajukan Konsultasi Sekarang",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // Widget Pembantu Khusus Pemilihan Tipe Layanan (Custom Card Radio)
  Widget _buildLayananCard({
    required String title,
    required String subtitle,
    required String value,
    required IconData icon,
    required Color activeColor,
  }) {
    final bool isSelected = _jenisLayanan == value;

    return InkWell(
      onTap: () {
        setState(() {
          _jenisLayanan = value;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? activeColor : Colors.white10,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: isSelected ? activeColor : Colors.white38, size: 22),
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: isSelected ? activeColor : Colors.white38, width: 2),
                    color: isSelected ? activeColor : Colors.transparent,
                  ),
                  child: isSelected
                      ? const Icon(Icons.circle, size: 8, color: Color(0xFF0A192F))
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(color: Colors.grey, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}