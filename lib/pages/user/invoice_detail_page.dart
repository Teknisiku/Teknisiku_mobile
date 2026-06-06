import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:teknisiku/service/detail_invoice_service.dart';
import 'package:teknisiku/pages/user/teknisi_profile_page.dart';
import 'package:teknisiku/pages/user/cabang_detail.dart';

class InvoiceDetailPage extends StatelessWidget {
  final String idTransaksi;
  const InvoiceDetailPage({super.key, required this.idTransaksi});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        title: const Text("Detail Keranjang"),
        backgroundColor: const Color(0xFF020C1B),
        elevation: 0,
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: DetailInvoiceService().getDetailInvoice(idTransaksi),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data;
          if (data == null) return const Center(child: Text("Data tidak ditemukan", style: TextStyle(color: Colors.white)));

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Teknisi
                _buildSectionTitle("Teknisi yang mengerjakan"),
                _buildCard([
                  if (data['teknisi'] != null)
                    ListTile(
                      onTap: () {
                        final idTeknisi = data['teknisi']?['id_teknisi'] ?? 
                                          data['teknisi']?['id'] ?? 
                                          data['teknisi']?['id_user'] ?? 
                                          data['id_teknisi'];
                        
                        if (idTeknisi != null && idTeknisi.toString().trim().toLowerCase() != 'null' && idTeknisi.toString().trim().isNotEmpty) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => TeknisiProfilePage(idTeknisi: idTeknisi.toString()),
                            ),
                          );
                        }
                      },
                      leading: CircleAvatar(
                        backgroundImage: NetworkImage(data['teknisi']?['pengguna']?['gambar_profile'] ?? '')
                      ),
                      title: Text(data['teknisi']?['pengguna']?['nama'] ?? 'Teknisi', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      subtitle: Text(data['teknisi']?['cabang']?['nama_cabang'] ?? '-', style: const TextStyle(color: Colors.grey)),
                      trailing: const Icon(Icons.chat_bubble, color: Colors.white),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      width: double.infinity,
                      child: const Column(
                        children: [
                          Icon(Icons.hourglass_empty, color: Colors.orange, size: 30),
                          SizedBox(height: 7),
                          Text("Menunggu Teknisi", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                          Text("Pesanan Anda sedang menunggu persetujuan teknisi", style: TextStyle(color: Colors.white38, fontSize: 11)),
                        ],
                      ),
                    ),
                ]),

                // 2. QR Code & Warning
                const SizedBox(height: 20),
                Center(
                  child: Column(children: [
                    Container(padding: const EdgeInsets.all(10), color: Colors.white, child: QrImageView(data: idTransaksi, size: 180)),
                    const SizedBox(height: 15),
                    Text("Kode Invoice : ${idTransaksi.substring(0, 8)}", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 15),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color(0xFF101D35), borderRadius: BorderRadius.circular(8)),
                      child: const Row(children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.orange),
                        SizedBox(width: 10),
                        Expanded(child: Text("Tolong berikan kode ini kepada teknisi ketika menyerahkan dan mengambil komponen", style: TextStyle(color: Colors.white70, fontSize: 12))),
                      ]),
                    ),
                  ]),
                ),

                // 3. Status Pesanan
                _buildSectionTitle("Status Pesanan"),
                _buildCard([
                  _buildStatusItem("Menunggu barang di antar ke teknisi", true),
                  _buildStatusItem("Menunggu antrian", false),
                  _buildStatusItem("Sedang dikerjakan teknisi", false),
                ]),

                // 4. Perangkat
                _buildSectionTitle("Perangkat yang digunakan"),
                _buildCard([
                  Row(children: [
                    Image.network(data['perangkat']['foto_perangkat'], width: 60, height: 60),
                    const SizedBox(width: 15),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(data['perangkat']['nama'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      Text("${data['perangkat']['merk']} ${data['perangkat']['model']}", style: const TextStyle(color: Colors.grey)),
                    ])
                  ])
                ]),

                // 5. Menu Antrian
                _buildSectionTitle("Menu Antrian"),
                Row(children: [
                  Expanded(child: _buildAntrianCard("Regular", "gratis", "1 - 2 Hari", true)),
                  const SizedBox(width: 10),
                  Expanded(child: _buildAntrianCard("Express", "Rp. 25.000", "< 1 Hari", false)),
                ]),

                // 6. Rincian Jasa (Dinamis)
                _buildSectionTitle("Rincian Jasa"),
                _buildCard([
                  if (data['detail_list'] != null && (data['detail_list'] as List).isNotEmpty)
                    ...(data['detail_list'] as List).map((jasa) => _buildRincianRow(
                      jasa['nama_layanan'] ?? 'Layanan', 
                      "Rp ${jasa['harga'] ?? '0'}"
                    )),
                  const Divider(color: Colors.white24),
                  _buildRincianRow("Total Biaya", "Rp ${data['total_bayar'] ?? '0'}", isBold: true),
                ]),

                // 7. Cabang Toko
                _buildSectionTitle("Tujuan Cabang"),
                GestureDetector(
                  onTap: () {
                    final idCabang = data['id_cabang']?.toString();
                    if (idCabang != null && idCabang.isNotEmpty) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CabangDetailPage(idCabang: idCabang),
                        ),
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF8C00),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.home_work_outlined, color: Colors.white, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Lokasi Servis', style: TextStyle(color: Colors.white70, fontSize: 11)),
                              Text(
                                data['cabang']?['nama_cabang'] ?? 'Nama Cabang',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 14),
                      ],
                    ),
                  ),
                ),

                // 8. Alamat Toko
                _buildSectionTitle("Alamat toko"),
                _buildCard([
                  Container(height: 120, color: Colors.grey, child: const Center(child: Text("Map Preview"))),
                  const SizedBox(height: 10),
                  Row(children: [const Icon(Icons.location_on, color: Colors.white), const SizedBox(width: 5), Expanded(child: Text(data['cabang']['alamat_lengkap'], style: const TextStyle(color: Colors.white)))]),
                ]),

                // 9. Gambar Konsultasi (Carousel)
                if (data['gambar_konsultasi'] != null && (data['gambar_konsultasi'] as List).isNotEmpty) ...[
                  _buildSectionTitle("Foto Kerusakan"),
                  SizedBox(
                    height: 150,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: (data['gambar_konsultasi'] as List).length,
                      separatorBuilder: (context, index) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final img = data['gambar_konsultasi'][index];
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            img['url_gambar'] ?? '',
                            width: 200,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              width: 200,
                              color: Colors.white10,
                              child: const Icon(Icons.broken_image, color: Colors.white24),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // 10. Deskripsi Konsultasi
                _buildSectionTitle("Deskripsi Konsultasi"),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: const Color(0xFF101D35), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
                  child: Text(
                    (data['deskripsi_konsultasi'] != null && data['deskripsi_konsultasi'].isNotEmpty) 
                        ? data['deskripsi_konsultasi'] 
                        : "Tidak ada deskripsi konsultasi",
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ),

                // 9. Tombol Aksi
                const SizedBox(height: 30),
                Row(children: [
                  Expanded(
                    child: SizedBox(height: 55, child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF58220), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))), onPressed: () {}, icon: const Icon(Icons.chat_bubble, color: Colors.white), label: const Text("Konsultasi"))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(height: 55, child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53935), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))), onPressed: () {}, icon: const Icon(Icons.delete, color: Colors.white), label: const Text("Batalkan"))),
                  ),
                ]),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- Helper Widgets ---
  Widget _buildSectionTitle(String title) => Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)));
  
  Widget _buildCard(List<Widget> children) => Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: const Color(0xFF101D35), borderRadius: BorderRadius.circular(12)), child: Column(children: children));

  Widget _buildStatusItem(String text, bool active) => Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [Icon(active ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: active ? Colors.blue : Colors.grey), const SizedBox(width: 10), Text(text, style: TextStyle(color: active ? Colors.white : Colors.grey))]));

  Widget _buildAntrianCard(String title, String price, String time, bool active) => Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: active ? const Color(0xFF101D35) : const Color(0xFF4E342E), border: active ? Border.all(color: Colors.blue) : null, borderRadius: BorderRadius.circular(8)), child: Column(children: [Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), Text(price, style: const TextStyle(color: Colors.white70)), const SizedBox(height: 5), const Text("Estimasi", style: TextStyle(color: Colors.grey, fontSize: 10)), Text(time, style: const TextStyle(color: Colors.white))]));

  Widget _buildRincianRow(String title, String val, {bool isBold = false}) => Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(title, style: const TextStyle(color: Colors.white)), Text(val, style: TextStyle(color: Colors.white, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, fontSize: isBold ? 16 : 14))]));
}