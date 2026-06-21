import 'package:flutter/material.dart';
import 'package:teknisiku/service/invoice_service.dart';
import 'package:teknisiku/pages/user/invoice_detail_page.dart';
import 'package:url_launcher/url_launcher.dart';

class DaftarInvoicePage extends StatefulWidget {
  const DaftarInvoicePage({super.key});

  @override
  State<DaftarInvoicePage> createState() => _DaftarInvoicePageState();
}

class _DaftarInvoicePageState extends State<DaftarInvoicePage> {
  late Future<List<Map<String, dynamic>>> _invoicesFuture;

  @override
  void initState() {
    super.initState();
    _refreshInvoices();
  }

  void _refreshInvoices() {
    setState(() {
      _invoicesFuture = InvoiceService().getInvoices();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B), // Warna Deep Blue latar belakang utama
      appBar: AppBar(
        title: const Text(
          'Daftar Invoice',
          style: TextStyle(
            color: Colors.white, 
            fontWeight: FontWeight.bold, 
            fontSize: 18,
          ),
        ),
        backgroundColor: const Color(0xFF020C1B),
        elevation: 0,
        automaticallyImplyLeading: false, // Menghilangkan tombol back default jika ini halaman utama tab
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFFFF8C00),
          backgroundColor: const Color(0xFF020C1B),
          onRefresh: () async {
            _refreshInvoices();
            await _invoicesFuture;
          },
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _invoicesFuture,
            builder: (context, snapshot) {
              // 1. Kondisi Loading saat menunggu response dari API Gateway
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: Color(0xFFFF8C00)), // Loading warna Orange menyala
                );
              }

              // 2. Kondisi jika terjadi error atau data transaksi kosong
              if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 200),
                    Center(
                      child: Text(
                        "Belum ada riwayat transaksi",
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                    ),
                  ],
                );
              }

              // 3. Kondisi saat data transaksi berhasil didapatkan
              final invoices = snapshot.data!;

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                itemCount: invoices.length,
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
              itemBuilder: (context, index) {
                final item = invoices[index];
                
                // Pemetaan data dinamis (mengantisipasi format object nested atau flat dari API)
                final cabang = item['cabang'] as Map<String, dynamic>?;
                final String storeName = cabang?['nama_cabang'] ?? item['nama_cabang'] ?? 'Teknisiku Cabang';
                final String storeLocation = cabang?['lokasi_cabang'] ?? item['lokasi_cabang'] ?? 'Lokasi tidak diketahui';
                final String avatarUrl = cabang?['logo_url'] ?? item['logo_url'] ?? '';
                
                // Memotong ID transaksi agar terlihat rapi sebagai kode invoice pendek
                final String fullId = item['id_transaksi']?.toString() ?? 'xxxxxx';
                final String invoiceId = fullId.length > 7 ? fullId.substring(0, 7) : fullId;
                
                final String deviceType = item['tipe_antrian'] ?? 'Perangkat'; 
                final String statusServis = item['status_servis'] ?? 'Ditunggu';

                // Ambil nomor telepon teknisi dengan lebih kuat (antisipasi object atau list)
                dynamic teknisiData = item['teknisi'];
                String? noTelp;
                if (teknisiData != null) {
                  dynamic penggunaData = teknisiData['pengguna'];
                  if (penggunaData is List && penggunaData.isNotEmpty) {
                    noTelp = penggunaData[0]['no_telp'];
                  } else if (penggunaData is Map) {
                    noTelp = penggunaData['no_telp'];
                  }
                  
                  // Jika masih kosong, coba no_telp_cabang sebagai cadangan
                  noTelp ??= teknisiData['cabang']?['no_telp_cabang'];
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: _buildInvoiceItem(
                    invoiceCode: 'Invoice $invoiceId',
                    storeName: storeName,
                    storeLocation: storeLocation,
                    deviceName: deviceType,
                    status: statusServis,
                    avatarUrl: avatarUrl,
                    idTransaksi: item['id_transaksi'].toString(),
                    noTelpTeknisi: noTelp,
                  ),
                );
              },
            );
          },
        ),
        ),
      ),
    );
  }

  // ==========================================
  // WIDGET HELPER: KARTU ITEM INVOICE
  // ==========================================
  Widget _buildInvoiceItem({
    required String invoiceCode,
    required String storeName,
    required String storeLocation,
    required String deviceName,
    required String status,
    required String avatarUrl,
    required String idTransaksi,
    String? noTelpTeknisi,
  }) {
    // Definisi variabel default untuk styling dinamis berdasarkan status_servis
    Color buttonColor = const Color(0xFF1E75E5); // Biru bawaan mockup
    String buttonText = status;

    // Logika pengkondisian UI sesuai dengan mockup gambar yang kamu berikan
    if (status.toLowerCase() == 'ditunggu') {
      buttonColor = const Color(0xFF1E75E5); 
      buttonText = 'Ditunggu          25 jam tersisa';
    } else if (status.toLowerCase() == 'nilai jasa') {
      buttonColor = const Color(0xFF1E75E5);
      buttonText = 'Nilai Jasa';
    } else if (status.toLowerCase() == 'selesai') {
      buttonColor = const Color(0xFF1E75E5);
      buttonText = 'Selesai';
    }

    // Helper untuk buka WhatsApp
    Future<void> launchWhatsApp(String? phone) async {
      if (phone == null || phone.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Nomor telepon teknisi tidak tersedia")),
          );
        }
        return;
      }
      
      // Normalisasi nomor telepon
      String formattedPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
      if (formattedPhone.startsWith('0')) {
        formattedPhone = '62${formattedPhone.substring(1)}';
      }
      
      final url = "https://wa.me/$formattedPhone";
      final uri = Uri.parse(url);
      
      try {
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } else {
          // Fallback: coba launch langsung tanpa canLaunchUrl (kadang canLaunchUrl false di Android 11+)
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Gagal membuka WhatsApp: $e")),
          );
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F), // Biru gelap container card sesuai mockup
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Bagian Logo/Avatar Brand Toko (Contoh: Lenovo)
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white,
                backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                child: avatarUrl.isEmpty
                    ? const Icon(Icons.store, color: Color(0xFF0A192F), size: 24)
                    : null,
              ),
              const SizedBox(width: 12),
              
              // 2. Bagian Detail Informasi (Kode Invoice, Nama Perangkat, Lokasi)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invoiceCode,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.location_on, color: Colors.grey, size: 12),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            storeLocation,
                            style: const TextStyle(color: Colors.grey, fontSize: 11),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      deviceName,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.laptop, color: Colors.grey, size: 12),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            storeName,
                            style: const TextStyle(color: Colors.grey, fontSize: 11),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              
              // 3. Bagian Icon WhatsApp di pojok kanan atas card
              GestureDetector(
                onTap: () => launchWhatsApp(noTelpTeknisi),
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Icon(Icons.chat, color: Colors.green, size: 24),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // 4. Tombol Status Utama
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => InvoiceDetailPage(idTransaksi: idTransaksi),
                  ),
                );
                if (mounted) {
                  _refreshInvoices();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: buttonColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(buttonText, style: const TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}
