import 'package:flutter/material.dart';
import 'package:teknisiku/pages/user/cabang_jasa_detail.dart';
import 'package:teknisiku/service/cabang_service.dart';

class CabangJasaTab extends StatefulWidget {
  final String idCabang;
  final Map<String, dynamic>? selectedDevice;
  final VoidCallback onSelectDevice;

  const CabangJasaTab({
    super.key,
    required this.idCabang,
    this.selectedDevice,
    required this.onSelectDevice,
  });

  @override
  State<CabangJasaTab> createState() => _CabangJasaTabState();
}

class _CabangJasaTabState extends State<CabangJasaTab> {
  final CabangService _cabangService = CabangService();
  late Future<List<dynamic>> _futureJasa;

  @override
  void initState() {
    super.initState();
    _futureJasa = _cabangService.getKatalogJasa(widget.idCabang);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDeviceSelector(),
        const SizedBox(height: 20),
        const Text(
          "Layanan Jasa",
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<dynamic>>(
          future: _futureJasa,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00)));
            }

            if (snapshot.hasError) {
              return Center(child: Text("Error: ${snapshot.error}", style: const TextStyle(color: Colors.white)));
            }

            final List<dynamic> daftarJasa = snapshot.data ?? [];

            if (daftarJasa.isEmpty) {
              return const Center(child: Text("Tidak ada jasa tersedia", style: TextStyle(color: Colors.white54)));
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: daftarJasa.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final jasa = daftarJasa[index];
                return _buildJasaCard(
                  title: jasa['nama_layanan'] ?? 'Layanan Tanpa Nama',
                  isRecommended: jasa['status_jasa'] == 'rekomendasi', 
                  rating: 4.8, 
                  reviews: 0,
                  price: jasa['estimasi_harga']?.toString() ?? '0',
                  deskripsi: jasa['deskripsi'] ?? '',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CabangJasaDetailPage(jasa: jasa),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildDeviceSelector() {
    final bool hasDevice = widget.selectedDevice != null;
    return InkWell(
      onTap: widget.onSelectDevice,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            Icon(
              hasDevice ? Icons.laptop_mac : Icons.add_to_queue,
              color: hasDevice ? const Color(0xFFFF8C00) : Colors.white38,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasDevice ? widget.selectedDevice!['nama'] : "Pilih Perangkat Anda",
                    style: TextStyle(
                      color: hasDevice ? Colors.white : Colors.white54,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    hasDevice 
                      ? "${widget.selectedDevice!['merk']} - ${widget.selectedDevice!['model']}"
                      : "Beritahu teknisi perangkat apa yang bermasalah",
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildJasaCard({
    required String title,
    required bool isRecommended,
    required double rating,
    required int reviews,
    required String price,
    required String deskripsi,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isRecommended) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.orange.withOpacity(0.5)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome, color: Colors.orange, size: 12),
                    SizedBox(width: 4),
                    Text("Rekomendasi", style: TextStyle(color: Colors.white, fontSize: 10)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                ...List.generate(5, (index) => Icon(index < 4 ? Icons.star : Icons.star_half, color: Colors.orange, size: 16)),
                const SizedBox(width: 8),
                Text("$rating", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              deskripsi.isNotEmpty ? deskripsi : "Tidak ada deskripsi layanan.",
              style: const TextStyle(color: Colors.white54, fontSize: 11, height: 1.5),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 45,
              child: ElevatedButton(
                onPressed: onTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF8C00),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text("Harga Jasa | Rp $price", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
