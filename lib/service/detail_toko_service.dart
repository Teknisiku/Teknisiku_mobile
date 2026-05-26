import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class DetailTokoService {
  // Singleton Pattern
  static final DetailTokoService _instance = DetailTokoService._internal();
  factory DetailTokoService() => _instance;
  DetailTokoService._internal();

  final String gatewayUrl = "http://192.168.1.192:3000/api";

  /// Ambil detail satu cabang berdasarkan ID
  Future<Map<String, dynamic>?> getCabangDetail(String cabangId) async {
    try {
      final String? token = AuthService.accessToken;

      if (token == null) {
        print("DEBUG ERROR: DetailTokoService tidak menemukan token.");
        return null;
      }

      final cleanToken = token.replaceAll('"', '').trim();

      final response = await http.get(
        Uri.parse("$gatewayUrl/cabang/$cabangId"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $cleanToken',
        },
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

  /// Ambil daftar toko/teknisi di dalam satu cabang
  Future<List<Map<String, dynamic>>> getTokoListByCabang(String cabangId) async {
    try {
      final String? token = AuthService.accessToken;

      if (token == null) {
        print("DEBUG ERROR: Token tidak ditemukan.");
        return [];
      }

      final cleanToken = token.replaceAll('"', '').trim();

      final response = await http.get(
        Uri.parse("$gatewayUrl/cabang/$cabangId/toko"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $cleanToken',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> rawData = json.decode(response.body);
        print("DEBUG SUCCESS: Ditemukan ${rawData.length} toko di cabang $cabangId.");
        return rawData.map((item) => Map<String, dynamic>.from(item)).toList();
      } else {
        print("DEBUG API ERROR: Status ${response.statusCode} - ${response.body}");
        return [];
      }
    } catch (e) {
      print("DEBUG EXCEPTION: Gagal mengambil list toko. Error: $e");
      return [];
    }
  }

  /// Tambah toko ke favorit
  Future<bool> toggleFavoriteToko(String tokoId) async {
    try {
      final String? token = AuthService.accessToken;
      if (token == null) return false;

      final cleanToken = token.replaceAll('"', '').trim();

      final response = await http.post(
        Uri.parse("$gatewayUrl/toko/$tokoId/favorit"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $cleanToken',
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print("DEBUG SUCCESS: Toggle favorit toko $tokoId berhasil.");
        return true;
      } else {
        print("DEBUG API ERROR: Status ${response.statusCode}");
        return false;
      }
    } catch (e) {
      print("DEBUG EXCEPTION: Gagal toggle favorit. Error: $e");
      return false;
    }
  }
}