import 'package:flutter/material.dart';
// Pastikan path ini sesuai dengan struktur folder Anda
import 'package:teknisiku/pages/nonuser/teknisi_jasa_tab.dart'; 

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
          // TAB 1: PRODUK (Placeholder sampai API produk siap)
          const Center(
            child: Text(
              "Daftar Produk Cabang\n(Belum Tersedia)", 
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            )
          ),
          
          // TAB 2: JASA (Memanggil file teknisi_jasa_tab.dart)
          const TeknisiJasaTab(),
        ],
      ),
    );
  }
}