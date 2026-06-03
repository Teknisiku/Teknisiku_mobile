import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:teknisiku/service/auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class DashboardService {
  // Singleton Pattern agar instance konsisten
  static final DashboardService _instance = DashboardService._internal();
  factory DashboardService() => _instance;
  DashboardService._internal();

  // Gunakan 10.0.2.2 jika menggunakan emulator Android untuk akses localhost PC
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";
  final AuthService _authService = AuthService();

  /// Fungsi mengambil data Cabang dari API Gateway
  Future<List<Map<String, dynamic>>> getNearbyBranches() async {
    try {
      // 1. Ambil token dari static getter di AuthService
      final String? token = AuthService.accessToken;

      if (token == null) {
        print("DEBUG ERROR: DashboardService tidak menemukan token. User mungkin belum login.");
        return [];
      }

      // Bersihkan token dari karakter kutip jika ada
      final cleanToken = token.replaceAll('"', '').trim();

      // 2. Request ke API Gateway endpoint /cabang
      final response = await http.get(
        Uri.parse("$gatewayUrl/cabang"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $cleanToken',
        },
      );

      if (response.statusCode == 200) {
        // Dekode response body menjadi List
        final List<dynamic> rawData = json.decode(response.body);
        
        print("DEBUG SUCCESS: Ditemukan ${rawData.length} data cabang di database.");

        // Pastikan konversi ke List<Map<String, dynamic>> aman
        return rawData.map((item) => Map<String, dynamic>.from(item)).toList();
      } else {
        print("DEBUG API ERROR: Status ${response.statusCode} - ${response.body}");
        return [];
      }
    } catch (e) {
      print("DEBUG EXCEPTION: Gagal memproses data cabang. Error: $e");
      return [];
    }
  }

  /// Fungsi mengambil data Profil User
  Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      // Mengambil profile yang sudah disimpan saat login di AuthService
      final profile = await _authService.getUserProfile();
      
      if (profile == null || profile.isEmpty) {
        print("DEBUG WARNING: Profil di memori kosong.");
        return null;
      }
      return profile;
    } catch (e) {
      print("DEBUG EXCEPTION Profile: $e");
      return null;
    }
  }
}