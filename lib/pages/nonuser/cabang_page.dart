import 'package:flutter/material.dart';
import 'package:teknisiku/service/cabangowner_service.dart';
import 'package:teknisiku/pages/nonuser/cabang_page_detail.dart';

class CabangPage extends StatefulWidget {
  const CabangPage({super.key});
  @override
  State<CabangPage> createState() => _CabangPageState();
}

class _CabangPageState extends State<CabangPage> {
  final CabangOwnerService _service = CabangOwnerService();
  List<dynamic> _daftarCabang = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCabang();
  }

  Future<void> _loadCabang({String query = ''}) async {
    setState(() => _isLoading = true);
    final data = await _service.getDaftarCabang(searchQuery: query);
    setState(() { _daftarCabang = data; _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(title: const Text("Manajemen Cabang", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), backgroundColor: const Color(0xFF020C1B)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              onChanged: (value) => _loadCabang(query: value),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(hintText: "Cari cabang...", hintStyle: const TextStyle(color: Colors.grey), prefixIcon: const Icon(Icons.search, color: Colors.grey), filled: true, fillColor: const Color(0xFF0A192F), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
            ),
          ),
          Expanded(
            child: _isLoading ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00))) : ListView.builder(
              padding: const EdgeInsets.only(bottom: 20, top: 8),
              itemCount: _daftarCabang.length,
              itemBuilder: (context, index) {
                final cabang = _daftarCabang[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildListCard(
                    title: cabang['nama_cabang']?.toString() ?? "Cabang",
                    subtitle: cabang['alamat_lengkap']?.toString() ?? "-",
                    icon: Icons.store_rounded,
                    color: const Color(0xFF1E6AFB),
                    statusApproval: (cabang['status_toko'] == true) ? 'AKTIF' : 'TIDAK AKTIF',
                    imageUrl: cabang['gambar']?.toString(),
                    rating: cabang['rating']?.toString(),
                    reviewCount: cabang['review_count']?.toString(),
                    teknisiCount: cabang['teknisi_aktif_count']?.toString(),
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => CabangPageDetail(idCabang: (cabang['id_cabang'] ?? cabang['id']).toString())));
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    String? statusApproval,
    bool? statusToko,
    String? imageUrl,
    String? rating,
    String? reviewCount,
    String? teknisiCount,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl != null && imageUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                imageUrl,
                width: 75,
                height: 75,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 75,
                  height: 75,
                  decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: color, size: 30),
                ),
              ),
            )
          else
            Container(
              width: 75,
              height: 75,
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 30),
            ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (statusApproval != null || statusToko != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        if (statusApproval != null) ...[
                          _buildBadge(
                            text: statusApproval.toUpperCase(),
                            color: (statusApproval.toLowerCase() == 'aktif' || statusApproval.toLowerCase() == 'disetujui') ? Colors.green
                                 : (statusApproval.toLowerCase() == 'pending' || statusApproval.toLowerCase() == 'pengajuan') ? Colors.orange
                                 : Colors.red,
                          ),
                          if (statusToko != null) const SizedBox(width: 6),
                        ],
                        if (statusToko != null)
                          _buildBadge(
                            text: statusToko ? 'BUKA' : 'TUTUP',
                            color: statusToko ? Colors.blueAccent : Colors.grey,
                          ),
                      ],
                    ),
                  ),
                Text(
                  title, 
                  maxLines: 1, 
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle, 
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white54, fontSize: 12)
                ),
                if ((rating != null && reviewCount != null) || teknisiCount != null) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (rating != null && reviewCount != null) ...[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, color: const Color(0xFFFF8C00), size: 14),
                            const SizedBox(width: 4),
                            Text("$rating ($reviewCount Review)", style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ],
                      if (teknisiCount != null) ...[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.people_alt_rounded, color: Colors.green, size: 14),
                            const SizedBox(width: 4),
                            Text("$teknisiCount Teknisi Aktif", style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right_rounded, color: Colors.white24),
        ],
      ),
    ));
  }

  Widget _buildBadge({required String text, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}