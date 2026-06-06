import 'package:flutter/material.dart';
import 'package:teknisiku/pages/user/cabang_detail.dart'; 
import 'package:teknisiku/service/teknisi_service.dart';

class TeknisiProfilePage extends StatelessWidget {
  final String idTeknisi;
  const TeknisiProfilePage({super.key, required this.idTeknisi});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: TeknisiService().getDetailTeknisi(idTeknisi),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF1E6AFB)),
            );
          }

          final data = snapshot.data;
          if (data == null) {
            return SafeArea(
              child: Column(
                children: [
                  _buildAppBarStatic(context),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Data teknisi tidak ditemukan',
                        style: TextStyle(color: Colors.white54),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          // ── Ekstrak data dengan key baru ──────────────────────────────
          final pengguna = (data['_pengguna'] is Map)
              ? Map<String, dynamic>.from(data['_pengguna'] as Map)
              : <String, dynamic>{};
          final cabang = (data['_cabang'] is Map)
              ? Map<String, dynamic>.from(data['_cabang'] as Map)
              : <String, dynamic>{};

          final nama = pengguna['nama']?.toString() ?? 'Teknisi';
          final email = pengguna['email']?.toString() ?? '-';
          final noTelp = pengguna['no_telp']?.toString() ?? 'Nomor belum didaftarkan';
          
          final foto = pengguna['gambar_profile']?.toString();
          final deskripsi = data['deskripsi']?.toString() ?? '';
          final namaCabang = cabang['nama_cabang']?.toString() ?? '-';
          final alamat = cabang['alamat_lengkap']?.toString() ?? '-';
          
          // Mengambil ID Cabang secara dinamis untuk keperluan navigasi klik detail cabang
          final idCabang = data['id_cabang']?.toString() ?? '';
          
          final jamOperasionalHariIni = data['jam_operasional_formatted']?.toString() ?? '08:00 - 17:00';

          // ── PROSES PARSING DATA 7 HARI DARI SUPABASE ──────────────────
          List<dynamic> listJamRaw = [];
          if (data['jam_operasional_list'] is List) {
            listJamRaw = data['jam_operasional_list'] as List;
          }

          final Map<String, String> mapJamKerja = {};
          for (var item in listJamRaw) {
            if (item is Map) {
              final hari = item['hari']?.toString().toLowerCase() ?? '';
              final buka = item['jam_buka']?.toString().substring(0, 5) ?? '08:00';
              final tutup = item['jam_tutup']?.toString().substring(0, 5) ?? '17:00';
              final isLibur = item['is_libur'] ?? false;

              mapJamKerja[hari] = isLibur ? 'Libur' : '$buka - $tutup';
            }
          }

          return SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // ── App Bar ────────────────────────────────────────────
                  _buildAppBarStatic(context),

                  const SizedBox(height: 12),

                  // ── Avatar & Nama ──────────────────────────────────────
                  Column(
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 48,
                            backgroundColor: const Color(0xFF0A192F),
                            backgroundImage:
                                (foto != null && foto.isNotEmpty)
                                    ? NetworkImage(foto)
                                    : null,
                            child: (foto == null || foto.isEmpty)
                                ? const Icon(Icons.person,
                                    color: Colors.white54, size: 40)
                                : null,
                          ),
                          Positioned(
                            bottom: 4,
                            right: 4,
                            child: Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF8C00),
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: const Color(0xFF020C1B),
                                    width: 2),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        nama,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Teknisi',
                        style:
                            TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // ── Konten Utama ───────────────────────────────────────
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A192F),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tentang Teknisi',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Deskripsi
                        _buildDotSection(
                          'Deskripsi Saya',
                          deskripsi.isNotEmpty
                              ? Text(
                                  deskripsi,
                                  style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13),
                                )
                              : const Text(
                                  'Belum ada deskripsi.',
                                  style: TextStyle(
                                      color: Colors.white38,
                                      fontSize: 13),
                                ),
                        ),

                        const SizedBox(height: 16),

                        // Kontak
                        _buildDotSection(
                          'Kontak Saya',
                          Column(
                            children: [
                              const SizedBox(height: 8),
                              _buildKontakTile(
                                icon: Icons.phone,
                                label: 'Nomor telpon',
                                value: noTelp,
                              ),
                              _buildKontakTile(
                                icon: Icons.email_outlined,
                                label: 'Email',
                                value: email,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Tempat Kerja
                        _buildDotSection(
                          'Tempat Saya Kerja',
                          Column(
                            children: [
                              const SizedBox(height: 8),

                              // 1. Nama Cabang (Mendukung Fitur Klik Menuju Halaman Detail)
                              GestureDetector(
                                onTap: () {
                                  if (idCabang.isNotEmpty) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => CabangDetailPage(idCabang: idCabang),
                                      ),
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('ID Cabang tidak ditemukan'),
                                        backgroundColor: Colors.redAccent,
                                      ),
                                    );
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF8C00),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                          Icons.home_work_outlined,
                                          color: Colors.white,
                                          size: 20),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Toko Teknisi',
                                              style: TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 11),
                                            ),
                                            Text(
                                              namaCabang,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                          Icons.arrow_forward_ios,
                                          color: Colors.white,
                                          size: 14),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 12),

                              // 2. WIDGET JAM OPERASIONAL EXPANDABLE
                              Theme(
                                data: Theme.of(context).copyWith(
                                  dividerColor: Colors.transparent,
                                  splashColor: Colors.transparent,
                                  highlightColor: Colors.transparent,
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF101D35),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: ExpansionTile(
                                    iconColor: Colors.white54,
                                    collapsedIconColor: Colors.white54,
                                    tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                                    leading: const Icon(
                                      Icons.access_time_filled,
                                      color: Colors.white54,
                                      size: 16,
                                    ),
                                    title: Transform.translate(
                                      offset: const Offset(-16, 0),
                                      child: const Text(
                                        'Jam Operasional Toko',
                                        style: TextStyle(
                                          color: Colors.white38,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                    subtitle: Transform.translate(
                                      offset: const Offset(-16, 0),
                                      child: Text(
                                        jamOperasionalHariIni,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(left: 14, right: 14, bottom: 12),
                                        child: Column(
                                          children: [
                                            const Divider(color: Colors.white12, height: 1),
                                            const SizedBox(height: 8),
                                            _buildRowHari('Senin', mapJamKerja['senin'] ?? jamOperasionalHariIni),
                                            _buildRowHari('Selasa', mapJamKerja['selasa'] ?? jamOperasionalHariIni),
                                            _buildRowHari('Rabu', mapJamKerja['rabu'] ?? jamOperasionalHariIni),
                                            _buildRowHari('Kamis', mapJamKerja['kamis'] ?? jamOperasionalHariIni),
                                            _buildRowHari('Jumat', mapJamKerja['jumat'] ?? jamOperasionalHariIni),
                                            _buildRowHari('Sabtu', mapJamKerja['sabtu'] ?? jamOperasionalHariIni),
                                            _buildRowHari('Minggu', mapJamKerja['minggu'] ?? jamOperasionalHariIni),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 12),

                              // 3. Alamat Toko
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF101D35),
                                  borderRadius:
                                      BorderRadius.circular(10),
                                ),
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.location_on,
                                        color: Colors.white54,
                                        size: 16),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        alamat,
                                        style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 13),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // Helper widget untuk baris hari di dalam dropdown jam operasional
  Widget _buildRowHari(String hari, String jam) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(hari, style: const TextStyle(color: Colors.white54, fontSize: 12)),
          Text(jam, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }

  // ── App Bar (static) ──────────────────────────────────────────────────────
  Widget _buildAppBarStatic(BuildContext context) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: Color(0xFF0A192F),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 15),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'Profile Teknisi',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ── Dot section ───────────────────────────────────────────────────────────
  Widget _buildDotSection(String title, Widget content) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              content,
            ],
          ),
        ),
      ],
    );
  }

  // ── Kontak tile ───────────────────────────────────────────────────────────
  Widget _buildKontakTile({
    required IconData icon,
    required String label,
    required String value,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF101D35),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white60, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: Colors.white38, fontSize: 11)),
                  Text(value,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}