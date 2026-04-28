import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:teknisiku/auth/auth_service.dart';

// Pastikan class AuthService ini ada, atau buat di file terpisah dan import

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117), // Deep Blue Dark Mode
      appBar: AppBar(
        title: const Text("Dashboard Teknisiku"),
        backgroundColor: const Color(0xFF161B22),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: AuthService().getUserProfile(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (snapshot.hasError || !snapshot.hasData) {
            return const Center(child: Text("Gagal mengambil data", style: TextStyle(color: Colors.white)));
          }
          
          final data = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Table(
              border: TableBorder.all(color: Colors.white24),
              columnWidths: const {
                0: FlexColumnWidth(1),
                1: FlexColumnWidth(2),
              },
              children: [
                _buildTableRow("ID User", data['id'].toString()),
                _buildTableRow("Nama", data['nama'] ?? "Tidak ada nama"),
                _buildTableRow("Email", Supabase.instance.client.auth.currentUser?.email ?? "-"),
                _buildTableRow("No Telp", data['no_telp'] ?? "-"),
                _buildTableRow("Verified", data['is_verified'].toString()),
              ],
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
          padding: const EdgeInsets.all(8.0),
          child: Text(label, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
        ),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text(value, style: const TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}