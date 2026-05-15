import 'package:flutter/material.dart';
import 'package:teknisiku/pages/user/dashboard.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  // Daftar halaman sesuai icon di HomeScreen.png
  final List<Widget> _pages = [
    const DashboardPage(),
    const Center(
      child: Text("Halaman Toko", style: TextStyle(color: Colors.white)),
    ),
    const Center(
      child: Text("Halaman Pesanan", style: TextStyle(color: Colors.white)),
    ),
    const Center(
      child: Text("Halaman Pesan", style: TextStyle(color: Colors.white)),
    ),
    const Center(
      child: Text("Halaman Pengguna", style: TextStyle(color: Colors.white)),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B), // Deep Blue
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          // Garis tipis di atas navbar agar terpisah halus dari konten
          border: Border(
            top: BorderSide(color: Colors.white.withOpacity(0.05), width: 1),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) => setState(() => _selectedIndex = index),
          type: BottomNavigationBarType.fixed,
          backgroundColor: const Color(
            0xFF0A192F,
          ), // Navy sedikit lebih terang dari background
          elevation: 0,
          selectedItemColor: const Color(0xFFFF8C00), // Aksen Orange
          unselectedItemColor: Colors.grey.withOpacity(0.5),
          selectedFontSize: 12,
          unselectedFontSize: 12,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.storefront_rounded),
              label: 'Toko',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.laptop_chromebook_rounded),
              label: 'Pesanan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline_rounded),
              label: 'Pesan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              label: 'Pengguna',
            ),
          ],
        ),
      ),
    );
  }
}
