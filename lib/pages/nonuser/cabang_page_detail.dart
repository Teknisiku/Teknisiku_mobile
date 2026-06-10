import 'package:flutter/material.dart';
import 'package:teknisiku/service/cabangdetail_service.dart';

class CabangPageDetail extends StatefulWidget {
  final String idCabang;
  const CabangPageDetail({super.key, required this.idCabang});

  @override
  State<CabangPageDetail> createState() => _CabangPageDetailState();
}

class _CabangPageDetailState extends State<CabangPageDetail> {
  final CabangDetailService _detailService = CabangDetailService();
  Map<String, dynamic>? _data;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    final data = await _detailService.getDetailCabang(widget.idCabang);
    setState(() {
      _data = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF020C1B),
        body: Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00))),
      );
    }

    if (_data == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF020C1B),
        appBar: AppBar(backgroundColor: const Color(0xFF020C1B)),
        body: const Center(child: Text("Gagal memuat detail", style: TextStyle(color: Colors.white))),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        title: Text(_data!['nama_cabang'] ?? "Detail Cabang", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF020C1B),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar Cabang
            if (_data!['gambar'] != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(_data!['gambar'], fit: BoxFit.cover, width: double.infinity, height: 200),
              ),
            const SizedBox(height: 16),
            
            // Informasi Dasar
            Text(_data!['nama_cabang'] ?? "", style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(_data!['alamat_lengkap'] ?? "-", style: const TextStyle(color: Colors.grey, fontSize: 16)),
            const SizedBox(height: 16),

            // Switch Status Toko
            Container(
              decoration: BoxDecoration(color: const Color(0xFF0A192F), borderRadius: BorderRadius.circular(12)),
              child: SwitchListTile(
                title: const Text("Status Toko (Aktif/Non-Aktif)", style: TextStyle(color: Colors.white)),
                value: _data!['status_toko'] ?? false,
                activeColor: const Color(0xFFFF8C00),
                onChanged: (val) async {
                  bool success = await _detailService.updateStatusToko(widget.idCabang, val);
                  if (success) {
                    setState(() => _data!['status_toko'] = val);
                  }
                },
              ),
            ),
            const SizedBox(height: 20),

            // Statistik (Penghasilan & Rating)
            Row(
              children: [
                Expanded(child: _buildStatCard("Penghasilan", "Rp ${_data!['total_penghasilan'] ?? 0}")),
                const SizedBox(width: 12),
                Expanded(child: _buildStatCard("Rating", "${_data!['rata_rata_skor'] ?? 0} ⭐")),
              ],
            ),
            const SizedBox(height: 20),

            // Review Pelanggan
            const Text("Review Pelanggan", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ...(_data!['reviews'] ?? []).map((r) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFF0A192F), borderRadius: BorderRadius.circular(8)),
              child: ListTile(
                title: Text(r['user'] ?? "User", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: Text(r['comment'] ?? "", style: const TextStyle(color: Colors.grey)),
              ),
            )).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF0A192F), borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}