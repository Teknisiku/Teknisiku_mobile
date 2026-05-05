import 'package:flutter/material.dart';
import 'package:teknisiku/auth/auth_service.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  // HELPER: Fungsi ini menjamin data diambil secara berurutan
  Future<Map<String, dynamic>> _fetchFullDashboardData() async {
    final authService = AuthService();

    // 1. Pastikan profil ada dulu
    final profile = await authService.getUserProfile();

    // 2. Baru ambil perangkat menggunakan ID dari profil di atas
    final devices = await authService.getUserDevices();

    return {'profile': profile, 'devices': devices};
  }

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        title: const Text("Dashboard Teknisiku"),
        backgroundColor: const Color(0xFF161B22),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authService.logout();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _fetchFullDashboardData(), // Panggil helper urutan di sini
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.blue),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                "Error: ${snapshot.error}",
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          final profileData = snapshot.data?['profile'] ?? {};
          final List<dynamic> devices = snapshot.data?['devices'] ?? [];

          return RefreshIndicator(
            onRefresh: () =>
                _fetchFullDashboardData(), // Bisa ditarik ke bawah buat refresh
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- SEKSI PROFIL ---
                  const Text(
                    "Informasi Profil",
                    style: TextStyle(
                      color: Colors.blue,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Table(
                    border: TableBorder.all(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    children: [
                      _buildTableRow(
                        "ID User",
                        profileData['id_user']?.toString() ?? "-",
                      ),
                      _buildTableRow("Nama", profileData['nama'] ?? "User"),
                      _buildTableRow("Email", profileData['email'] ?? "-"),
                      _buildTableRow("No Telp", profileData['no_telp'] ?? "-"),
                      _buildTableRow(
                        "Role",
                        profileData['role']?.toString().toUpperCase() ?? "-",
                      ),
                      _buildTableRow(
                        "Verified",
                        profileData['is_verified'] == true ? "Ya" : "Tidak",
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // --- SEKSI PERANGKAT ---
                  const Text(
                    "Perangkat Saya",
                    style: TextStyle(
                      color: Colors.blue,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (devices.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          "Belum ada perangkat terdaftar.",
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: devices.length,
                      itemBuilder: (context, index) {
                        final device = devices[index];
                        return Card(
                          color: const Color(0xFF1A212A),
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: ListTile(
                            leading: const Icon(
                              Icons.laptop_mac,
                              color: Colors.blue,
                            ),
                            title: Text(
                              device['nama'] ?? "Tanpa Nama",
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "${device['merk']} ${device['model']} - Status: ${device['status']}",
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                // MENAMPILKAN ID USER DI SINI
                                Text(
                                  "Owner ID: ${device['id_owner']}",
                                  style: TextStyle(
                                    color: Colors.blue.withOpacity(0.7),
                                    fontSize: 10,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ),
                            trailing: const Icon(
                              Icons.chevron_right,
                              color: Colors.white24,
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  TableRow _buildTableRow(String label, String value) {
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
