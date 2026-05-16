import 'package:flutter/material.dart';
import 'package:teknisiku/service/dashboard_service.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/pages/user/perangkat_saya.dart';

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  final DashboardService _dashboardService = DashboardService();
  final AuthService _authService = AuthService();
  late Future<Map<String, dynamic>?> _profileFuture;
  late Future<List<dynamic>> _devicesFuture;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = _dashboardService.getUserProfile();
    _devicesFuture = _authService.getUserDevices();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Profil Saya",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            const SizedBox(height: 20),

            // --- SECTION: HEADER PROFIL ---
            FutureBuilder<Map<String, dynamic>?>(
              future: _profileFuture,
              builder: (context, snapshot) {
                String name = "Memuat...";
                String username = "@user";
                String? avatarUrl;

                if (snapshot.connectionState == ConnectionState.done &&
                    snapshot.hasData) {
                  name = snapshot.data!['nama'] ?? "Ray Egan Primodium";
                  username = "${snapshot.data!['email'] ?? 'rayganteng123'}";
                  avatarUrl = snapshot.data!['gambar_profile'];
                }

                return Column(
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor: const Color(0xFF1E6AFB),
                          backgroundImage: avatarUrl != null
                              ? NetworkImage(avatarUrl)
                              : null,
                          child: avatarUrl == null
                              ? const Icon(
                                  Icons.person,
                                  size: 50,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFF8C00),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.edit,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      username,
                      style: const TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 32),

            _buildSectionHeader("Personal"),
            FutureBuilder<List<dynamic>>(
              future: _devicesFuture,
              builder: (context, snapshot) {
                String subtitle = "Memuat...";
                if (snapshot.connectionState == ConnectionState.done) {
                  if (snapshot.hasData) {
                    subtitle = "${snapshot.data!.length} Perangkat Terdaftar";
                  } else {
                    subtitle = "Gagal memuat data";
                  }
                }
                return _buildSettingCard(
                  icon: Icons.laptop_mac_rounded,
                  title: "Perangkat Saya",
                  subtitle: subtitle,
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const PerangkatSayaPage()));
                  },
                );
              },
            ),
            _buildSettingCard(
              icon: Icons.favorite_rounded,
              title: "Favorit Saya",
              subtitle: "Toko dan Layanan Tersimpan",
              onTap: () {},
            ),

            const SizedBox(height: 24),

            _buildSectionHeader("Account Center"),
            _buildSettingCard(
              icon: Icons.person_outline_rounded,
              title: "Ubah Profil",
              onTap: () {},
            ),
            _buildSettingCard(
              icon: Icons.settings_suggest_outlined,
              title: "Ubah Konfigurasi Akun",
              onTap: () {},
            ),

            const SizedBox(height: 24),

            // --- BUTTON LOGOUT ---
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: _isLoggingOut ? null : _showLogoutConfirmation,
                icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                label: const Text(
                  "Keluar Akun",
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Colors.redAccent),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        title: const Text("Keluar", style: TextStyle(color: Colors.white)),
        content: const Text(
          "Apakah Anda yakin ingin keluar?",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () async {
              // 1. Tutup dialog segera
              Navigator.pop(dialogContext);

              // 2. Tandai sedang proses logout
              setState(() => _isLoggingOut = true);

              // 3. Jalankan logout
              await AuthService.logout();

              // 4. Navigasi ke Login
              if (mounted) {
                Navigator.of(context, rootNavigator: true)
                    .pushNamedAndRemoveUntil('/login', (route) => false);
              }
            },
            child: const Text(
              "Keluar",
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              color: const Color(0xFFFF8C00),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingCard({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF1E6AFB).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: const Color(0xFF1E6AFB), size: 24),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              )
            : null,
        trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
      ),
    );
  }
}
