import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class DashboardService {
  // Singleton Pattern agar instance konsisten
  static final DashboardService _instance = DashboardService._internal();
  factory DashboardService() => _instance;
  DashboardService._internal();

  final String gatewayUrl = "http://10.55.169.223:3000/api";
  final AuthService _authService = AuthService();

  // ─── Helper: Header dengan token ─────────────────────────────────────────────
  Map<String, String>? _authHeaders() {
    final String? token = AuthService.accessToken;
    if (token == null) {
      print("DEBUG ERROR: Token tidak ditemukan. User mungkin belum login.");
      return null;
    }
    final cleanToken = token.replaceAll('"', '').trim();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $cleanToken',
    };
  }

  /// Fungsi mengambil semua data Cabang dari API Gateway
  Future<List<Map<String, dynamic>>> getNearbyBranches() async {
    try {
      final headers = _authHeaders();
      if (headers == null) return [];

      final response = await http.get(
        Uri.parse("$gatewayUrl/cabang"),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final List<dynamic> rawData = json.decode(response.body);
        print("DEBUG SUCCESS: Ditemukan ${rawData.length} data cabang di database.");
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

  /// Fungsi mengambil detail satu Cabang berdasarkan ID
  /// Digunakan saat navigasi ke DetailTokoPage
  Future<Map<String, dynamic>?> getCabangById(String cabangId) async {
    try {
      final headers = _authHeaders();
      if (headers == null) return null;

      final response = await http.get(
        Uri.parse("$gatewayUrl/cabang/$cabangId"),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        print("DEBUG SUCCESS: Detail cabang $cabangId berhasil diambil.");
        return data;
      } else {
        print("DEBUG API ERROR: Status ${response.statusCode} - ${response.body}");
        return null;
      }
    } catch (e) {
      print("DEBUG EXCEPTION: Gagal mengambil detail cabang. Error: $e");
      return null;
    }
  }

  /// Fungsi mengambil data Profil User
  Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      final profile = await _authService.getUserProfile();

      if (profile.isEmpty) {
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