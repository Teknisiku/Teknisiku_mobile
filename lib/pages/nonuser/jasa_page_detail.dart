import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/jasa_service.dart';
import 'edit_jasa_page.dart';

class JasaPageDetail extends StatefulWidget {
  final Map<String, dynamic> jasaData;
  final List<String> semuaIdCabang; 
  
  const JasaPageDetail({super.key, required this.jasaData, required this.semuaIdCabang});

  @override
  State<JasaPageDetail> createState() => _JasaPageDetailState();
}

class _JasaPageDetailState extends State<JasaPageDetail> {
  final JasaService _jasaService = JasaService();
  Map<String, dynamic>? _detailData;
  bool _isLoading = true;
  bool _isStatusAktif = false;
  bool _updatingStatus = false;
  List<String> _gambarList = [];
  int _currentGambarIndex = 0;

  // Cek apakah user adalah teknisi (Read-Only)
  bool get _isReadOnly {
    final role = (AuthService.currentUserProfile?['role'] ?? 'user').toString().toLowerCase();
    return role == 'teknisi';
  }

  @override
  void initState() {
    super.initState();
    _isStatusAktif = (widget.jasaData['status_jasa'] ?? '').toString().toLowerCase() == 'aktif';
    
    // Inisialisasi gambar utama
    final String? mainImg = widget.jasaData['gambar'];
    if (mainImg != null && mainImg.isNotEmpty) {
      _gambarList.add(mainImg);
    }
    
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    final String idJasa = (widget.jasaData['id_katalog_jasa'] ?? widget.jasaData['id_jasa'] ?? widget.jasaData['id'] ?? '').toString();
    final data = await _jasaService.getDetailKatalogJasa(idJasa);
    if (mounted) {
      setState(() {
        _detailData = data;
        
        // Tambahkan sub_gambar jika ada di detail response
        if (data != null && data['sub_gambar'] != null && data['sub_gambar'] is List) {
          for (var img in (data['sub_gambar'] as List)) {
            final String imgStr = img.toString();
            if (!_gambarList.contains(imgStr)) {
              _gambarList.add(imgStr);
            }
          }
        }
        
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleStatus(bool val) async {
    if (_isReadOnly) return; // Keamanan tambahan
    final String idJasa = (widget.jasaData['id_katalog_jasa'] ?? widget.jasaData['id_jasa'] ?? widget.jasaData['id'] ?? '').toString();
    final String namaLayanan = widget.jasaData['nama_layanan'] ?? '';
    
    setState(() => _updatingStatus = true);
    
    final success = await _jasaService.updateStatusJasaSemuaCabang(
      idKatalogJasaUtama: idJasa,
      idCabangList: widget.semuaIdCabang,
      namaLayanan: namaLayanan,
      status: val,
    );
    
    if (mounted) {
      setState(() {
        _updatingStatus = false;
        if (success) _isStatusAktif = val;
      });

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(success ? "Status berhasil diubah untuk SEMUA cabang" : "Gagal mengubah status di semua cabang"),
        backgroundColor: success ? Colors.green : Colors.redAccent,
      ));
    }
  }

  Future<void> _confirmDelete() async {
    final String namaLayanan = widget.jasaData['nama_layanan'] ?? 'Tanpa Nama';
    final String idJasa = (widget.jasaData['id_katalog_jasa'] ?? widget.jasaData['id_jasa'] ?? widget.jasaData['id'] ?? '').toString();

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1A2236),
        title: const Text("Hapus Jasa", style: TextStyle(color: Colors.white)),
        content: Text('Hapus "$namaLayanan" dari SEMUA cabang?', style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text("Batal", style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true), 
            child: const Text("Hapus Semua", style: TextStyle(color: Colors.white))
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      
      final success = await _jasaService.deleteKatalogJasaSemuaCabang(
        idKatalogJasaUtama: idJasa,
        idCabangList: widget.semuaIdCabang,
        namaLayanan: namaLayanan,
      );

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Jasa berhasil dihapus dari semua cabang"), backgroundColor: Colors.green));
          Navigator.pop(context, true); 
        } else {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal menghapus jasa."), backgroundColor: Colors.redAccent));
        }
      }
    }
  }

  String _formatHarga(dynamic number) {
    double value = 0;
    if (number is int) value = number.toDouble();
    else if (number is double) value = number;
    else if (number is String) value = double.tryParse(number) ?? 0;

    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(value);
  }

  String _formatTanggal(String? tanggal) {
    if (tanggal == null) return '-';
    try {
      final dt = DateTime.parse(tanggal).toLocal();
      return DateFormat('dd MMM yyyy').format(dt);
    } catch (_) {
      return tanggal;
    }
  }

  Widget _buildCarousel() {
    if (_gambarList.isEmpty) {
      return Container(
        height: 280, width: double.infinity,
        color: const Color(0xFF1A2236),
        child: const Icon(Icons.build_rounded, color: Colors.white30, size: 50),
      );
    }

    return Stack(
      children: [
        SizedBox(
          height: 280,
          child: PageView.builder(
            itemCount: _gambarList.length,
            onPageChanged: (index) => setState(() => _currentGambarIndex = index),
            itemBuilder: (context, index) {
              return Image.network(
                _gambarList[index], fit: BoxFit.cover, width: double.infinity,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: const Color(0xFF1A2236),
                  child: const Center(child: Icon(Icons.broken_image, color: Colors.white30, size: 50)),
                ),
              );
            },
          ),
        ),
        // Counter kanan bawah
        Positioned(
          bottom: 16, right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: Colors.black.withOpacity(0.6), borderRadius: BorderRadius.circular(20)),
            child: Text('${_currentGambarIndex + 1} / ${_gambarList.length}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ),
        // Dot indicators
        if (_gambarList.length > 1)
          Positioned(
            bottom: 16, left: 0, right: 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _gambarList.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _currentGambarIndex == i ? 20 : 8, height: 8,
                  decoration: BoxDecoration(
                    color: _currentGambarIndex == i ? const Color(0xFFE8A020) : Colors.white38,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _infoCard({required IconData icon, required String label, required String value}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFF1A2236), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFE8A020), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                const SizedBox(height: 2),
                Text(value.isEmpty ? '-' : value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransaksiCard(Map<String, dynamic> t) {
    final status = t['status_servis']?.toString() ?? 'Selesai';
    final tanggal = _formatTanggal(t['tanggal']?.toString());
    final kode = t['kode_transaksi'] ?? "#INV-000";
    final user = t['nama_user'] ?? 'Anonim';
    final skor = t['skor_review'] as int?;
    final komentar = t['komentar_review']?.toString();

    Color statusColor = Colors.green;
    if (status.toLowerCase().contains('proses')) statusColor = Colors.blue;
    if (status.toLowerCase().contains('menunggu')) statusColor = Colors.orange;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFF1A2236), borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(tanggal, style: const TextStyle(color: Colors.white54, fontSize: 12)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: statusColor.withOpacity(0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: statusColor)),
                child: Text(status.toUpperCase(), style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(kode, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          Text("User: $user", style: const TextStyle(color: Colors.white70, fontSize: 13)),
          
          if (skor != null) ...[
            const SizedBox(height: 12),
            const Divider(color: Colors.white12),
            const SizedBox(height: 8),
            Row(
              children: [
                Row(children: List.generate(5, (i) => Icon(i < skor ? Icons.star : Icons.star_border, color: const Color(0xFFE8A020), size: 16))),
                const SizedBox(width: 8),
                Text('$skor/5', style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ),
            if (komentar != null && komentar.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('"$komentar"', style: const TextStyle(color: Colors.white70, fontSize: 13, fontStyle: FontStyle.italic)),
            ],
          ]
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color mainBg = Color(0xFF0A0E1A);
    const Color cardBg = Color(0xFF1A2236);
    const Color accentColor = Color(0xFFE8A020);

    final String namaLayanan = widget.jasaData['nama_layanan'] ?? 'Tanpa Nama';
    final String hargaStr = _formatHarga(widget.jasaData['estimasi_harga']);
    final String deskripsi = widget.jasaData['deskripsi'] ?? 'Tidak ada deskripsi';
    final List transaksi = _detailData?['transaksi'] ?? [];

    return Scaffold(
      backgroundColor: mainBg,
      appBar: AppBar(
        backgroundColor: mainBg,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
          ),
        ),
        title: const Text('Detail Jasa', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: _isReadOnly ? [] : [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            color: cardBg,
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            onSelected: (value) async {
              if (value == 'edit') {
                final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => EditJasaPage(jasaData: widget.jasaData, semuaIdCabang: widget.semuaIdCabang)));
                if (result == true && mounted) {
                  _fetchDetail();
                }
              } else if (value == 'hapus') {
                await _confirmDelete();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, color: accentColor, size: 18), SizedBox(width: 8), Text('Edit Semua', style: TextStyle(color: Colors.white))])),
              const PopupMenuItem(value: 'hapus', child: Row(children: [Icon(Icons.delete_forever, color: Colors.redAccent, size: 18), SizedBox(width: 8), Text('Hapus Semua', style: TextStyle(color: Colors.white))])),
            ],
          ),
        ],
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator(color: accentColor))
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCarousel(),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: Text(namaLayanan, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold))),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: _isStatusAktif ? Colors.green.withOpacity(0.2) : Colors.grey.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: _isStatusAktif ? Colors.green : Colors.grey),
                              ),
                              child: Text(_isStatusAktif ? 'Aktif' : 'Nonaktif', style: TextStyle(color: _isStatusAktif ? Colors.greenAccent : Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(hargaStr, style: const TextStyle(color: accentColor, fontSize: 24, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 20),

                        // Toggle Status Container
                        if (!_isReadOnly) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(12)),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Status Jasa (Semua Cabang)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 2),
                                    Text(_isStatusAktif ? 'Jasa tersedia untuk dipesan' : 'Jasa tidak tersedia sementara', style: TextStyle(color: _isStatusAktif ? Colors.greenAccent : Colors.white38, fontSize: 12)),
                                  ],
                                ),
                                _updatingStatus 
                                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: accentColor, strokeWidth: 2))
                                    : Switch(value: _isStatusAktif, onChanged: _toggleStatus, activeColor: accentColor),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        _infoCard(icon: Icons.verified_outlined, label: 'Garansi Layanan', value: widget.jasaData['garansi'] ?? 'Tidak ada'),
                        const SizedBox(height: 20),

                        const Text('Deskripsi Layanan', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity, padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(12)),
                          child: Text(deskripsi, style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.6)),
                        ),
                        const SizedBox(height: 24),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Riwayat Transaksi & Review', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: accentColor.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                              child: Text('${transaksi.length} transaksi', style: const TextStyle(color: accentColor, fontSize: 12)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        if (transaksi.isEmpty)
                          Container(
                            width: double.infinity, padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(12)),
                            child: const Center(child: Text('Belum ada transaksi untuk jasa ini', style: TextStyle(color: Colors.white38))),
                          )
                        else
                          ...transaksi.map((t) => _buildTransaksiCard(t as Map<String, dynamic>)),

                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}