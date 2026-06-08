import 'package:flutter/material.dart';
import 'package:teknisiku/service/teknisi_transaksi_service.dart';

class TeknisiPilihItemPage extends StatefulWidget {
  const TeknisiPilihItemPage({super.key});

  @override
  State<TeknisiPilihItemPage> createState() => _TeknisiPilihItemPageState();
}

class _TeknisiPilihItemPageState extends State<TeknisiPilihItemPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TeknisiTransaksiService _service = TeknisiTransaksiService();
  
  List<dynamic> _katalogJasa = [];
  List<dynamic> _katalogProduk = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchKatalog();
  }

  Future<void> _fetchKatalog() async {
    try {
      final jasa = await _service.getKatalogJasa();
      final produk = await _service.getKatalogProduk();
      setState(() {
        _katalogJasa = jasa;
        _katalogProduk = produk;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF020C1B),
        title: const Text("Pilih Item & Layanan", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFFF8C00),
          labelColor: const Color(0xFFFF8C00),
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: "Produk"),
            Tab(text: "Jasa"),
          ],
        ),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00)))
        : TabBarView(
            controller: _tabController,
            children: [
              _buildList(_katalogProduk, isProduk: true),
              _buildList(_katalogJasa, isProduk: false),
            ],
          ),
    );
  }

  Widget _buildList(List<dynamic> items, {required bool isProduk}) {
    if (items.isEmpty) {
      return const Center(child: Text("Katalog kosong", style: TextStyle(color: Colors.grey)));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final String name = (isProduk ? item['nama_produk'] : item['nama_layanan'])?.toString() ?? "-";
        final String price = item['estimasi_harga']?.toString() ?? "0";

        return GestureDetector(
          onTap: () => Navigator.pop(context, {'type': isProduk ? 'produk' : 'jasa', 'data': item}),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF0A192F),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(isProduk ? Icons.memory : Icons.settings_suggest, color: const Color(0xFFFF8C00), size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 4),
                      Text(isProduk ? "Stok: ${item['stok'] ?? 0}" : "Layanan Servis", style: const TextStyle(color: Colors.grey, fontSize: 11)),
                      const SizedBox(height: 8),
                      Text("Rp $price", style: const TextStyle(color: Color(0xFFFF8C00), fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                ),
                const Icon(Icons.add_circle_outline, color: Color(0xFFFF8C00)),
              ],
            ),
          ),
        );
      },
    );
  }
}
