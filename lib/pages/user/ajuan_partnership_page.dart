import 'package:flutter/material.dart';
import 'package:teknisiku/pages/user/ajuan_toko_form.dart'; // Renamed from ajuan_owner.dart
import 'package:teknisiku/pages/user/ajuan_teknisi.dart'; // New page

class AjuanPartnershipPage extends StatefulWidget {
  const AjuanPartnershipPage({super.key});

  @override
  State<AjuanPartnershipPage> createState() => _AjuanPartnershipPageState();
}

class _AjuanPartnershipPageState extends State<AjuanPartnershipPage> with SingleTickerProviderStateMixin {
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
    const Color primaryBg = Color(0xFF020C1B);
    const Color accentOrange = Color(0xFFFF8C00);

    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Ajukan Kemitraan",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: accentOrange,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal),
          tabs: const [
            Tab(text: "Ajukan Toko"),
            Tab(text: "Ajukan Teknisi"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          AjuanTokoForm(), // The refactored form for store application
          AjuanTeknisiPage(), // The new form for technician application
        ],
      ),
    );
  }
}