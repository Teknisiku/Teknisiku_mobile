import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:teknisiku/service/jasa_service.dart';
import 'edit_jasa_page.dart'; // Import halaman edit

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

  @override
  void initState() {
    super.initState();
    _isStatusAktif = (widget.jasaData['status_jasa'] ?? '').toString().toLowerCase() == 'aktif';
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    final String idJasa = (widget.jasaData['id_katalog_jasa'] ?? widget.jasaData['id_jasa'] ?? widget.jasaData['id'] ?? '').toString();
    final data = await _jasaService.getDetailKatalogJasa(idJasa);
    if (mounted) {
      setState(() {
        _detailData = data;
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleStatus(bool val) async {
    final String idJasa = (widget.jasaData['id_katalog_jasa'] ?? widget.jasaData['id_jasa'] ?? widget.jasaData['id'] ?? '').toString();
    final String namaLayanan = widget.jasaData['nama_layanan'] ?? '';
    
    setState(() => _isStatusAktif = val);
    
    final success = await _jasaService.updateStatusJasaSemuaCabang(
      idKatalogJasaUtama: idJasa,
      idCabangList: widget.semuaIdCabang,
      namaLayanan: namaLayanan,
      status: val,
    );
    
    if (!success && mounted) {
      setState(() => _isStatusAktif = !val);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal mengubah status di semua cabang"), backgroundColor: Colors.redAccent));
    } else if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Status berhasil diubah untuk SEMUA cabang"), backgroundColor: Colors.green));
    }
  }

  // FUNGSI HAPUS YANG SUDAH TERBUKTI BEKERJA 100%
  Future<void> _confirmDelete() async {
    final String namaLayanan = widget.jasaData['nama_layanan'] ?? 'Tanpa Nama';
    final String idJasa = (widget.jasaData['id_katalog_jasa'] ?? widget.jasaData['id_jasa'] ?? widget.jasaData['id'] ?? '').toString();

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Hapus Jasa", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text('Hapus "$namaLayanan" dari SEMUA cabang?', style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text("Batal", style: TextStyle(color: Colors.grey))),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true), 
            child: const Text("Hapus Semua", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))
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
          // Kembali ke halaman utama dengan mengirim true agar list ter-refresh otomatis!
          Navigator.pop(context, true); 
        } else {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal menghapus jasa."), backgroundColor: Colors.redAccent));
        }
      }
    }
  }

  String formatRupiah(dynamic number) {
    if (number == null) return "Rp 0";
    return NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0).format(number is int ? number : double.parse(number.toString()).toInt());
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF041023);
    const Color cardBg = Color(0xFF14253A);
    const Color accentOrange = Color(0xFFF37B1D);

    final String namaLayanan = widget.jasaData['nama_layanan'] ?? 'Tanpa Nama';
    final String hargaStr = formatRupiah(widget.jasaData['estimasi_harga']);
    final String? gambarUrl = widget.jasaData['gambar'];
    final String deskripsi = widget.jasaData['deskripsi'] ?? 'Tidak ada deskripsi';

    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        title: const Text("Detail Jasa", style: TextStyle(color: Colors.white)), 
        backgroundColor: primaryBg, 
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          // MEMASUKKAN KEBAB MENU (TITIK TIGA) KE APP BAR DETAIL
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            color: const Color(0xFF14253A),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onSelected: (value) async {
              if (value == 'edit') {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => EditJasaPage(jasaData: widget.jasaData, semuaIdCabang: widget.semuaIdCabang)),
                );
                // Jika edit berhasil, kembali ke halaman utama untuk merestart data
                if (result == true && mounted) {
                  Navigator.pop(context, true); 
                }
              } else if (value == 'hapus') {
                await _confirmDelete();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(children: [Icon(Icons.edit, color: Colors.white, size: 18), SizedBox(width: 8), Text("Edit Semua", style: TextStyle(color: Colors.white))]),
              ),
              const PopupMenuItem(
                value: 'hapus',
                child: Row(children: [Icon(Icons.delete_forever, color: Colors.redAccent, size: 18), SizedBox(width: 8), Text("Hapus Semua", style: TextStyle(color: Colors.redAccent))]),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator(color: accentOrange))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity, height: 200,
                    decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(16), image: (gambarUrl != null && gambarUrl.isNotEmpty) ? DecorationImage(image: NetworkImage(gambarUrl), fit: BoxFit.cover) : null),
                    child: (gambarUrl == null || gambarUrl.isEmpty) ? const Icon(Icons.build_rounded, color: Colors.white24, size: 64) : null,
                  ),
                  const SizedBox(height: 20),

                  Text(namaLayanan, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(hargaStr, style: const TextStyle(color: accentOrange, fontSize: 18, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 24),

                  // Switch Status
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(12)),
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text("Status Jasa Aktif (Semua Cabang)", style: TextStyle(color: Colors.white, fontSize: 14)),
                      value: _isStatusAktif, activeColor: accentOrange, onChanged: _toggleStatus,
                    ),
                  ),
                  const SizedBox(height: 24),

                  const Text("Informasi Layanan", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _buildDetailItem("Garansi", widget.jasaData['garansi'] ?? 'Tidak ada'),
                  _buildDetailItem("Deskripsi", deskripsi),
                  const SizedBox(height: 24),

                  const Text("Riwayat Transaksi & Review", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  if ((_detailData?['transaksi'] ?? []).isEmpty)
                    const Center(child: Padding(padding: EdgeInsets.all(20), child: Text("Belum ada transaksi untuk jasa ini", style: TextStyle(color: Colors.white54))))
                  else
                    ...(_detailData!['transaksi'] as List).map((t) => _buildTransactionCard(t)),
                ],
              ),
            ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Padding(padding: const EdgeInsets.only(bottom: 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)), const SizedBox(height: 4), Text(value, style: const TextStyle(color: Colors.white, fontSize: 14))]));
  }

  Widget _buildTransactionCard(dynamic t) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFF14253A), borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(t['kode_transaksi'] ?? "#INV-000", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), Text(t['tanggal'] ?? "-", style: const TextStyle(color: Colors.white54, fontSize: 11))]),
          const Divider(color: Colors.white10, height: 16),
          Text("User: ${t['nama_user'] ?? 'Anonim'}", style: const TextStyle(color: Colors.white, fontSize: 13)),
        ],
      ),
    );
  }
}