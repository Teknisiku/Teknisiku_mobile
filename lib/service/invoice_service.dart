import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class InvoiceService {
  // Singleton Pattern agar instance konsisten
  static final InvoiceService _instance = InvoiceService._internal();
  factory InvoiceService() => _instance;
  InvoiceService._internal();

  // URL Gateway disamakan dengan DashboardService kamu
  // final String gatewayUrl = "http://10.36.147.133:3000/api";
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  /// Fungsi mengambil data Invoice Transaksi dari API Gateway
  Future<List<Map<String, dynamic>>> getInvoices() async {
    try {
      // 1. Ambil token dari static getter di AuthService
      final String? token = AuthService.accessToken;

      if (token == null) {
        print("DEBUG ERROR: InvoiceService tidak menemukan token. User mungkin belum login.");
        return [];
      }

      // Bersihkan token dari karakter kutip jika ada
      final cleanToken = token.replaceAll('"', '').trim();

      // 2. Request ke API Gateway endpoint /transaksi
      // Catatan: Pastikan endpoint backend-mu memang '/transaksi' atau ganti sesuai API backend kamu
      final response = await http.get(
        Uri.parse("$gatewayUrl/transaksi"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $cleanToken',
        },
      );

      if (response.statusCode == 200) {
        // Dekode response body menjadi List
        final List<dynamic> rawData = json.decode(response.body);
        
        print("DEBUG SUCCESS: Ditemukan ${rawData.length} data transaksi di database.");

        // Pastikan konversi ke List<Map<String, dynamic>> aman
        return rawData.map((item) => Map<String, dynamic>.from(item)).toList();
      } else {
        print("DEBUG API ERROR (Invoice): Status ${response.statusCode} - ${response.body}");
        return [];
      }
    } catch (e) {
      print("DEBUG EXCEPTION: Gagal memproses data invoice. Error: $e");
      return [];
    }
  }
}