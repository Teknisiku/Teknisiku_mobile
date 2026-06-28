import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:teknisiku/service/auth_service.dart'; // Sesuaikan jika lokasi path-nya berbeda

class TransaksiDetailPage extends StatefulWidget {
  final Map<String, dynamic> transaksi;

  const TransaksiDetailPage({super.key, required this.transaksi});

  @override
  State<TransaksiDetailPage> createState() => _TransaksiDetailPageState();
}

class _TransaksiDetailPageState extends State<TransaksiDetailPage> {
  bool _isLoading = true;
  List<dynamic> _itemsDetail = [];

  @override
  void initState() {
    super.initState();
    _loadDetailTransaksi();
  }

  Future<void> _loadDetailTransaksi() async {
    final String idTransaksi = (widget.transaksi['id_transaksi'] ?? widget.transaksi['id'] ?? widget.transaksi['transaksi_id'] ?? '').toString();
    
    // Cegah error jika id_transaksi kosong
    if (idTransaksi.isEmpty || idTransaksi == 'null') {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final String baseUrl = dotenv.env['GATEWAY_URL'] ?? "";
      final String cleanUrl = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
      final String token = AuthService.accessToken?.replaceAll('"', '').trim() ?? '';

      // Memanggil endpoint GET /filter dari detailtransaksi.js
      final response = await http.get(
        Uri.parse('$cleanUrl/detail-transaksi/filter?id_transaksi=$idTransaksi'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (mounted) {
          setState(() {
            // Mengambil array "detail_list" sesuai response dari backend Anda
            _itemsDetail = decoded['detail_list'] ?? [];
            _isLoading = false;
          });
        }
      } else {
        throw Exception("Gagal memuat detail transaksi: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("ERROR Load Detail Transaksi: $e");
      if (mounted) {
        setState(() => _isLoading = false);
        // Tampilkan snackbar jika fetch API gagal
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal memuat rincian item transaksi'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color mainBg = Color(0xFF020C1B);
    const Color cardBg = Color(0xFF0A192F);
    const Color accentColor = Color(0xFFFF8C00);

    // Variabel parent (Nota utama)
    final t = widget.transaksi;
    final kode = t['kode_transaksi'] ?? '#INV-000';
    final status = (t['status_servis'] ?? 'Selesai').toString().toUpperCase();
    final user = t['nama_user'] ?? t['user'] ?? 'Anonim';
    final totalBayar = double.tryParse(t['total_bayar']?.toString() ?? '0') ?? 0;
    final metodeBayar = t['metode_bayar'] ?? 'Cash / Transfer';

    return Scaffold(
      backgroundColor: mainBg,
      appBar: AppBar(
        backgroundColor: mainBg,
        elevation: 0,
        title: const Text('Detail Nota Transaksi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: accentColor))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- CARD HEADER NOTA TRANSAKSI ---
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(14)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(kode, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: Colors.green.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                              child: Text(status, style: const TextStyle(color: Colors.greenAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Divider(color: Colors.white12),
                        ),
                        _buildRowInfo('Pelanggan', user),
                        const SizedBox(height: 8),
                        _buildRowInfo('Metode Bayar', metodeBayar.toString().toUpperCase()),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // --- DAFTAR ITEM DARI DETAIL_TRANSAKSI ---
                  const Text('Rincian Biaya & Komponen', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),

                  // Jika tidak ada data item di API
                  if (_itemsDetail.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(12)),
                      child: const Center(
                        child: Text('Belum ada rincian item untuk transaksi ini', style: TextStyle(color: Colors.white38)),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _itemsDetail.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = _itemsDetail[index];
                        
                        // Menyesuaikan dengan key JSON dari backend (/filter)
                        final String namaItem = item['nama'] ?? 'Item Tanpa Nama';
                        final double harga = double.tryParse(item['harga']?.toString() ?? '0') ?? 0;
                        final String tipe = item['tipe'] ?? 'produk';

                        // Membedakan Icon berdasarkan tipe (Jasa atau Produk)
                        final IconData itemIcon = tipe.toLowerCase() == 'jasa' 
                            ? Icons.handyman_rounded 
                            : Icons.memory_rounded;

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(12)),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                backgroundColor: Colors.white10,
                                radius: 16,
                                child: Icon(itemIcon, color: accentColor, size: 16),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      namaItem, 
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13), 
                                      maxLines: 2, 
                                      overflow: TextOverflow.ellipsis
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      tipe.toUpperCase(),
                                      style: const TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _formatHarga(harga), // Harga di backend sudah diakumulasikan (* jumlah)
                                style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  
                  const SizedBox(height: 24),
                  const Divider(color: Colors.white12),
                  const SizedBox(height: 12),

                  // --- TOTAL AKHIR ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Pembayaran', style: TextStyle(color: Colors.white70, fontSize: 14)),
                      Text(
                        // Jika totalBayar dari tabel induk kosong/0, gunakan kalkulasi manual
                        _formatHarga(totalBayar > 0 ? totalBayar : _hitungTotalDariItems()),
                        style: const TextStyle(color: accentColor, fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40), // Jarak di bawah scroll
                ],
              ),
            ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // HELPERS
  // ═════════════════════════════════════════════════════════════════════════
  
  Widget _buildRowInfo(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 13)),
        Text(value, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w500, fontSize: 13)),
      ],
    );
  }

  double _hitungTotalDariItems() {
    double total = 0;
    for (var item in _itemsDetail) {
      final double harga = double.tryParse(item['harga']?.toString() ?? '0') ?? 0;
      // Jumlah (quantity) tidak dikalikan lagi karena logic backend Anda 
      // (item.harga_produk * item.jumlah) sudah menanganinya.
      total += harga; 
    }
    return total;
  }

  String _formatHarga(double value) {
    return NumberFormat.currency(
      locale: 'id_ID', 
      symbol: 'Rp ', 
      decimalDigits: 0
    ).format(value);
  }
}