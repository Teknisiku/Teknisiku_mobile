import 'dart:async';
import 'package:flutter/material.dart';
import 'package:teknisiku/pages/nonuser/dashboard.dart';
import 'package:teknisiku/pages/nonuser/owner_dashboard.dart';
import 'package:teknisiku/pages/nonuser/owner_teknisi_page.dart';
import 'package:teknisiku/pages/nonuser/owner_produk_page.dart';
import 'package:teknisiku/pages/nonuser/teknisi_antrian_page.dart';
import 'package:teknisiku/pages/nonuser/teknisi_item_page.dart';
import 'package:teknisiku/pages/user/dashboard.dart';
import 'package:teknisiku/pages/user/setting_page.dart';
import 'package:teknisiku/service/dashboard_service.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/pages/user/chat_list_page.dart';
import 'package:teknisiku/pages/user/daftar_invoice.dart';
import 'package:teknisiku/pages/user/daftar_cabang.dart';
import 'package:teknisiku/pages/nonuser/qr_scan_page.dart';
import 'package:teknisiku/main.dart';
import 'package:teknisiku/pages/nonuser/cabang_page.dart';
import 'package:teknisiku/pages/nonuser/jasa_page.dart';
import 'package:teknisiku/service/notification_service.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _CustomCenterDockedLocation extends FloatingActionButtonLocation {
  const _CustomCenterDockedLocation();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final Offset standardOffset =
        FloatingActionButtonLocation.centerDocked.getOffset(scaffoldGeometry);
    return Offset(standardOffset.dx, standardOffset.dy + 8);
  }
}

class _MainScreenState extends State<MainScreen> with RouteAware {
  final DashboardService _dashboardService = DashboardService();
  final NotificationService _notifService = NotificationService();
  StreamSubscription? _notifSubscription;
  DateTime _lastNotifTime = DateTime.now();
  int _selectedIndex = 0;
  late Future<Map<String, dynamic>?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = _dashboardService.getUserProfile();
    _initNotificationListener();
  }

  void _initNotificationListener() {
    AuthService().loadSession().then((_) {
      _notifSubscription =
          _notifService.getNotificationStream().listen((notifications) {
        if (notifications.isNotEmpty) {
          final latest = notifications.first;
          final createdAt =
              DateTime.parse(latest['created_at']).toLocal();

          if (createdAt.isAfter(_lastNotifTime) &&
              latest['is_read'] == false) {
            _lastNotifTime = createdAt;

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        latest['title'] ?? 'Notifikasi Baru',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
                      Text(
                        latest['body'] ?? '',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.white70),
                      ),
                    ],
                  ),
                  backgroundColor: const Color(0xFF14293D),
                  duration: const Duration(seconds: 4),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  action: SnackBarAction(
                    label: 'LIHAT',
                    textColor: const Color(0xFFFF8C00),
                    onPressed: () {},
                  ),
                ),
              );
            }
          }
        }
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    routeObserver.subscribe(this, ModalRoute.of(context)!);
  }

  @override
  void dispose() {
    _notifSubscription?.cancel();
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    if (AuthService.currentUserProfile == null) {
      debugPrint('MainScreen: User sudah logout, mengabaikan refresh.');
      return;
    }

    debugPrint('MainScreen: Kembali terdeteksi, refresh background...');

    _dashboardService.getUserProfile().then((updatedProfile) {
      if (!mounted || updatedProfile == null) return;

      final String oldRole =
          (AuthService.currentUserProfile?['role'] ?? 'user')
              .toString()
              .toLowerCase();
      final String newRole =
          (updatedProfile['role'] ?? 'user').toString().toLowerCase();

      if (oldRole != newRole) {
        debugPrint('MainScreen: Perubahan role terdeteksi, rebuild layout...');
        setState(() {
          _profileFuture = Future.value(updatedProfile);
        });
      }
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
              child:
                  CircularProgressIndicator(color: Color(0xFFFF8C00)),
            ),
          );
        }

        String role = 'user';
        if (snapshot.hasData && snapshot.data != null) {
          role = (snapshot.data!['role'] ?? 'user')
              .toString()
              .toLowerCase();
        }

        if (role == 'owner') {
          return _buildOwnerLayout();
        } else if (role == 'teknisi') {
          return _buildTeknisiLayout();
        } else {
          return _buildUserOrAdminLayout();
        }
      },
    );
  }

  // ── LAYOUT USER / ADMIN ───────────────────────────────────────────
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
              icon: Icon(Icons.home_filled), label: 'Beranda'),
          BottomNavigationBarItem(
              icon: Icon(Icons.storefront), label: 'Cabang'),
          BottomNavigationBarItem(
              icon: Icon(Icons.assignment_outlined), label: 'Pesanan'),
          BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline), label: 'Pesan'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline), label: 'Profil'),
        ],
      ),
    );
  }

  // ── LAYOUT TEKNISI ────────────────────────────────────────────────
  // TeknisiItemPage mengambil id_cabang sendiri via getIdCabangTeknisi()
  // sehingga tidak perlu parameter apapun dari MainScreen.
  Widget _buildTeknisiLayout() {
    final List<Widget> teknisiPages = [
      const NonUserDashboardPage(),
      const TeknisiAntrianPage(),
      const QRScanPage(),
      const TeknisiItemPage(), // ← tidak butuh parameter
      const SettingPage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      // IndexedStack agar state tiap tab tidak hilang saat pindah navbar
      body: IndexedStack(
        index: _selectedIndex,
        children: teknisiPages,
      ),
      floatingActionButtonLocation: const _CustomCenterDockedLocation(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => setState(() => _selectedIndex = 2),
        backgroundColor: const Color(0xFFFF8C00),
        shape: const CircleBorder(),
        child: const Icon(Icons.qr_code_scanner_rounded,
            color: Colors.white, size: 28),
      ),
      bottomNavigationBar: _buildBottomAppBar(
        items: [
          _AppBarItem(icon: Icons.home_filled, index: 0, label: 'Dashboard'),
          _AppBarItem(
              icon: Icons.assignment_rounded, index: 1, label: 'Antrian'),
          _AppBarItem(
              icon: Icons.inventory_2_rounded, index: 3, label: 'Item'),
          _AppBarItem(icon: Icons.person, index: 4, label: 'Profil'),
        ],
      ),
    );
  }

  // ── LAYOUT OWNER ──────────────────────────────────────────────────
  Widget _buildOwnerLayout() {
    final List<Widget> ownerPages = [
      const OwnerDashboardPage(),
      const CabangPage(),
      const OwnerTeknisiPage(),
      const OwnerProdukPage(),
      const JasaPage(),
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
              icon: Icon(Icons.analytics_outlined), label: 'Dashboard'),
          BottomNavigationBarItem(
              icon: Icon(Icons.store_rounded), label: 'Cabang'),
          BottomNavigationBarItem(
              icon: Icon(Icons.engineering_rounded), label: 'Teknisi'),
          BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_outlined), label: 'Produk'),
          BottomNavigationBarItem(
              icon: Icon(Icons.handyman_rounded), label: 'Jasa'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline), label: 'Profil'),
        ],
      ),
    );
  }

  Widget _buildBottomAppBar({required List<_AppBarItem> items}) {
    return BottomAppBar(
      color: const Color(0xFF0A192F),
      shape: const CircularNotchedRectangle(),
      notchMargin: 5,
      height: 56,
      padding: EdgeInsets.zero,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildBarButton(items[0]),
          _buildBarButton(items[1]),
          const SizedBox(width: 40),
          _buildBarButton(items[2]),
          _buildBarButton(items[3]),
        ],
      ),
    );
  }

  Widget _buildBarButton(_AppBarItem item) {
    final bool isSelected = _selectedIndex == item.index;
    return InkWell(
      onTap: () => setState(() => _selectedIndex = item.index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            item.icon,
            color: isSelected
                ? const Color(0xFFFF8C00)
                : Colors.grey,
            size: 20,
          ),
          const SizedBox(height: 2),
          Text(
            item.label,
            style: TextStyle(
              color: isSelected
                  ? const Color(0xFFFF8C00)
                  : Colors.grey,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _AppBarItem {
  final IconData icon;
  final int index;
  final String label;

  _AppBarItem({
    required this.icon,
    required this.index,
    required this.label,
  });
}