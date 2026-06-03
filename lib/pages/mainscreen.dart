import 'package:flutter/material.dart';
import 'package:teknisiku/pages/nonuser/dashboard.dart';
import 'package:teknisiku/pages/user/dashboard.dart';
import 'package:teknisiku/pages/user/setting_page.dart';
import 'package:teknisiku/service/dashboard_service.dart';
import 'package:teknisiku/pages/user/daftar_cabang.dart';


class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final DashboardService _dashboardService = DashboardService();
  int _selectedIndex = 0;
  late Future<Map<String, dynamic>?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = _dashboardService.getUserProfile();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        // 1. State Menunggu: Tampilkan loading screen dengan tema Deep Blue
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: const Color(0xFF020C1B),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFFFF8C00)),
            ),
          );
        }

        // Ambil data role dari snapshot Supabase kamu, default ke 'user' jika gagal
        String role = "user";
        if (snapshot.hasData && snapshot.data != null) {
          role = (snapshot.data!['role'] ?? "user").toString().toLowerCase();
        }

        // 2. KONDISI PERCABANGAN BERDASARKAN ROLE
        if (role == "teknisi" || role == "owner") {
          return _buildTeknisiOrOwnerLayout();
        } else {
          // Default untuk 'user' atau 'admin' ke dashboard pencarian toko biasa
          return _buildUserOrAdminLayout();
        }
      },
    );
  }

  // ==========================================
  // LAUOUT 1: USER / ADMIN (Dashboard Pencarian)
  // ==========================================
  Widget _buildUserOrAdminLayout() {
    // List halaman untuk navigasi user biasa
    final List<Widget> userPages = [
      const DashboardPage(), // Halaman Toko Terdekat yang kamu buat kemarin
      const DaftarCabangPage(),
      const Center(child: Text("Halaman Pesanan Saya", style: TextStyle(color: Colors.white))),
      const Center(child: Text("Halaman Pesan", style: TextStyle(color: Colors.white))),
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
        selectedItemColor: const Color(0xFFFF8C00), // Aksen Orange aktif
        unselectedItemColor: Colors.grey,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: "Beranda"),
          BottomNavigationBarItem(icon: Icon(Icons.storefront), label: "Toko"),
          BottomNavigationBarItem(icon: Icon(Icons.assignment_outlined), label: "Pesanan"),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline), label: "Pesan"),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: "Pengguna"),
        ],
      ),
    );
  }

  // ==========================================
  // LAYOUT 2: TEKNISI / OWNER (Ringkasan Pekerjaan)
  // ==========================================
  Widget _buildTeknisiOrOwnerLayout() {
    // List halaman khusus Teknisi (Sesuai mockup Home teknisi.png kamu)
    final List<Widget> teknisiPages = [
      const NonUserDashboardPage(), // <--- Masukkan widget Ringkasan Pekerjaan di sini
      const Center(child: Text("Halaman Chat", style: TextStyle(color: Colors.white))),
      const Center(child: Text("Fitur Scan QR Code", style: TextStyle(color: Colors.white))),
      const Center(child: Text("Kelola Toko Cabang", style: TextStyle(color: Colors.white))),
      const SettingPage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: IndexedStack(
        index: _selectedIndex,
        children: teknisiPages,
      ),
      // Gunakan FAB FloatingActionButton di tengah untuk "Scan QR" sesuai gambar kamu
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          setState(() => _selectedIndex = 2); // Langsung lompat ke index 2 (Scan QR)
        },
        backgroundColor: const Color(0xFFFF8C00), // Orange terang untuk Scan
        shape: const CircleBorder(),
        child: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white, size: 28),
      ),
      bottomNavigationBar: BottomAppBar(
        color: const Color(0xFF0A192F),
        shape: const CircularNotchedRectangle(),
        notchMargin: 6,
        child: Container(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Sisi Kiri FAB (Beranda & Chat)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MaterialButton(
                    minWidth: 60,
                    onPressed: () => setState(() => _selectedIndex = 0),
                    child: Icon(
                      Icons.home_filled,
                      color: _selectedIndex == 0 ? const Color(0xFFFF8C00) : Colors.grey,
                    ),
                  ),
                  MaterialButton(
                    minWidth: 60,
                    onPressed: () => setState(() => _selectedIndex = 1),
                    child: Icon(
                      Icons.chat_bubble_rounded,
                      color: _selectedIndex == 1 ? const Color(0xFFFF8C00) : Colors.grey,
                    ),
                  ),
                ],
              ),
              // Sisi Kanan FAB (Toko & Profil)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MaterialButton(
                    minWidth: 60,
                    onPressed: () => setState(() => _selectedIndex = 3),
                    child: Icon(
                      Icons.shopping_bag_outlined,
                      color: _selectedIndex == 3 ? const Color(0xFFFF8C00) : Colors.grey,
                    ),
                  ),
                  MaterialButton(
                    minWidth: 60,
                    onPressed: () => setState(() => _selectedIndex = 4),
                    child: Icon(
                      Icons.person,
                      color: _selectedIndex == 4 ? const Color(0xFFFF8C00) : Colors.grey,
                    ),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}