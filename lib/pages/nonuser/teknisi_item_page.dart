import 'package:flutter/material.dart';

class TeknisiItemPage extends StatefulWidget {
  const TeknisiItemPage({super.key});

  @override
  State<TeknisiItemPage> createState() => _TeknisiItemPageState();
}

class _TeknisiItemPageState extends State<TeknisiItemPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
        title: const Text("Item & Layanan", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildProdukList(),
          _buildJasaList(),
        ],
      ),
    );
  }

  Widget _buildProdukList() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildItemCard(
          title: "SSD Samsung 980 Pro 1TB",
          category: "Penyimpanan",
          price: "Rp 1.500.000",
          stock: "5 Unit",
          icon: Icons.memory,
        ),
        const SizedBox(height: 12),
        _buildItemCard(
          title: "RAM Corsair Vengeance 16GB",
          category: "Memory",
          price: "Rp 900.000",
          stock: "12 Unit",
          icon: Icons.settings_input_component,
        ),
      ],
    );
  }

  Widget _buildJasaList() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildItemCard(
          title: "Instalasi OS & Driver",
          category: "Software",
          price: "Rp 150.000",
          stock: "-",
          icon: Icons.computer,
        ),
        const SizedBox(height: 12),
        _buildItemCard(
          title: "Cleaning & Ganti Thermal Paste",
          category: "Maintenance",
          price: "Rp 100.000",
          stock: "-",
          icon: Icons.cleaning_services,
        ),
      ],
    );
  }

  Widget _buildItemCard({
    required String title,
    required String category,
    required String price,
    required String stock,
    required IconData icon,
  }) {
    return Container(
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
            child: Icon(icon, color: const Color(0xFFFF8C00), size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Text(category, style: const TextStyle(color: Colors.grey, fontSize: 11)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(price, style: const TextStyle(color: Color(0xFFFF8C00), fontWeight: FontWeight.bold, fontSize: 13)),
                    if (stock != "-")
                      Text("Stok: $stock", style: const TextStyle(color: Colors.grey, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
