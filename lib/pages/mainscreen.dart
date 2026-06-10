import 'package:flutter/material.dart';
import 'package:teknisiku/pages/nonuser/dashboard.dart';
import 'package:teknisiku/pages/nonuser/owner_dashboard.dart';
import 'package:teknisiku/pages/nonuser/owner_teknisi_page.dart';
import 'package:teknisiku/pages/nonuser/owner_produk_page.dart';
import 'package:teknisiku/pages/user/dashboard.dart';
import 'package:teknisiku/pages/user/setting_page.dart';
import 'package:teknisiku/service/dashboard_service.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/pages/user/chat_list_page.dart';
import 'package:teknisiku/pages/user/daftar_invoice.dart';
import 'package:teknisiku/pages/user/daftar_cabang.dart';
import 'package:teknisiku/main.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with RouteAware {
  final DashboardService _dashboardService = DashboardService();
  int _selectedIndex = 0;
  late Future<Map<String, dynamic>?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = _dashboardService.getUserProfile();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    routeObserver.subscribe(this, ModalRoute.of(context)!);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    if (AuthService.currentUserProfile == null) {
      debugPrint("MainScreen: User sudah logout, mengabaikan refresh.");
      return;
    }

    // REVISI: Jalankan refresh data profile di background tanpa membuat FutureBuilder memicu loading ulang
    debugPrint("MainScreen: Kembali terdeteksi, me-refresh data otomatis di background...");
    _dashboardService.getUserProfile().then((updatedProfile) {
      if (!mounted) return;
      // Jika butuh memicu update UI setelah data di background selesai di-fetch:
      setState(() {
        _profileFuture = Future.value(updatedProfile);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF020C1B),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFFFF8C00)),
            ),
          );
        }

        String role = "user";
        if (snapshot.hasData && snapshot.data != null) {
          role = (snapshot.data!['role'] ?? "user").toString().toLowerCase();
        }

        if (role == "owner") {
          return _buildOwnerLayout();
        } else if (role == "teknisi") {
          return _buildTeknisiLayout();
        } else {
          return _buildUserOrAdminLayout();
        }
      },
    );
  }

  // --- LAYOUT USER / ADMIN ---
  Widget _buildUserOrAdminLayout() {
    final List<Widget> userPages = [
      const DashboardPage(),
      const DaftarCabangPage(),
      const DaftarInvoicePage(),
      const ChatListPage(),
      const SettingPage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: IndexedStack(
        index: _selectedIndex,
        children: userPages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF0A192F),
        selectedItemColor: const Color(0xFFFF8C00),
        unselectedItemColor: Colors.grey,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_filled), label: "Beranda"),
          BottomNavigationBarItem(
              icon: Icon(Icons.storefront), label: "Cabang"),
          BottomNavigationBarItem(
              icon: Icon(Icons.assignment_outlined), label: "Pesanan"),
          BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline), label: "Pesan"),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline), label: "Profil"),
        ],
      ),
    );
  }

  // --- LAYOUT TEKNISI ---
  Widget _buildTeknisiLayout() {
    final List<Widget> teknisiPages = [
      const NonUserDashboardPage(),
      const ChatListPage(),
      const Center(
          child: Text("Fitur Scan QR Code",
              style: TextStyle(color: Colors.white))),
      const Center(
          child: Text("Antrian Cabang",
              style: TextStyle(color: Colors.white))),
      const SettingPage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: IndexedStack(
        index: _selectedIndex,
        children: teknisiPages,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        onPressed: () => setState(() => _selectedIndex = 2),
        backgroundColor: const Color(0xFFFF8C00),
        shape: const CircleBorder(),
        child: const Icon(Icons.qr_code_scanner_rounded,
            color: Colors.white, size: 28),
      ),
      bottomNavigationBar: _buildBottomAppBar(
        items: [
          _AppBarItem(icon: Icons.home_filled, index: 0),
          _AppBarItem(icon: Icons.chat_bubble_rounded, index: 1),
          _AppBarItem(icon: Icons.assignment_turned_in_rounded, index: 3),
          _AppBarItem(icon: Icons.person, index: 4),
        ],
      ),
    );
  }

  // --- LAYOUT OWNER ---
  Widget _buildOwnerLayout() {
    final List<Widget> ownerPages = [
      const OwnerDashboardPage(),
      const Center(
          child: Text("Manajemen Cabang",
              style: TextStyle(color: Colors.white))),
      const OwnerTeknisiPage(),
      const OwnerProdukPage(),
      const Center(
          child: Text("Layanan Jasa",
              style: TextStyle(color: Colors.white))),
      const SettingPage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: IndexedStack(
        index: _selectedIndex,
        children: ownerPages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF0A192F),
        selectedItemColor: const Color(0xFFFF8C00),
        unselectedItemColor: Colors.grey,
        selectedFontSize: 10,
        unselectedFontSize: 10,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.analytics_outlined), label: "Dashboard"),
          BottomNavigationBarItem(
              icon: Icon(Icons.store_rounded), label: "Cabang"),
          BottomNavigationBarItem(
              icon: Icon(Icons.engineering_rounded), label: "Teknisi"),
          BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_outlined), label: "Produk"),
          BottomNavigationBarItem(
              icon: Icon(Icons.handyman_rounded), label: "Jasa"),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline), label: "Profil"),
        ],
      ),
    );
  }

  Widget _buildBottomAppBar({required List<_AppBarItem> items}) {
    return BottomAppBar(
      color: const Color(0xFF0A192F),
      shape: const CircularNotchedRectangle(),
      notchMargin: 6,
      child: SizedBox(
        height: 60,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: items
                  .sublist(0, 2)
                  .map((item) => _buildBarButton(item))
                  .toList(),
            ),
            Row(
              children: items
                  .sublist(2)
                  .map((item) => _buildBarButton(item))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarButton(_AppBarItem item) {
    return MaterialButton(
      minWidth: 60,
      onPressed: () => setState(() => _selectedIndex = item.index),
      child: Icon(
        item.icon,
        color: _selectedIndex == item.index
            ? const Color(0xFFFF8C00)
            : Colors.grey,
      ),
    );
  }
}

class _AppBarItem {
  final IconData icon;
  final int index;
  _AppBarItem({required this.icon, required this.index});
}