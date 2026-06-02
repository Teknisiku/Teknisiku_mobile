import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class KonfigurasiPenggunaService {
  static final KonfigurasiPenggunaService _instance = KonfigurasiPenggunaService._internal();
  factory KonfigurasiPenggunaService() => _instance;
  KonfigurasiPenggunaService._internal();

  // Gunakan IP lokal / server API kamu
  final String gatewayUrl = "http://192.168.18.175:3000/api";

  /// 1. FUNGSI MENGAMBIL DATA PROFIL DARI API
  Future<Map<String, dynamic>?> getProfilAktif() async {
    try {
      final String? token = AuthService.accessToken;
      if (token == null) return null;

      final cleanToken = token.replaceAll('"', '').trim();

      // TODO: Sesuaikan endpoint ini dengan rute API GET profil kamu (contoh: /pengguna/profil)
      final response = await http.get(
        Uri.parse("$gatewayUrl/pengguna/profil"), // Ganti jika rutenya berbeda
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $cleanToken',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        // Sesuaikan dengan struktur response JSON dari API-mu
        return data['data'] ?? data; 
      } else {
        print("DEBUG API ERROR (GET Profil): ${response.statusCode}");
        return null;
      }
    } catch (e) {
      print("DEBUG EXCEPTION getProfilAktif: $e");
      return null;
    }
  }

  /// 2. FUNGSI MENYIMPAN PERUBAHAN KE API
  Future<bool> updateProfil({
    required String nama,
    required String email,
    required String noTelp,
    required String password,
  }) async {
    try {
      final String? token = AuthService.accessToken;
      if (token == null) return false;

      final cleanToken = token.replaceAll('"', '').trim();

      // Siapkan payload (data yang mau dikirim ke backend)
      Map<String, dynamic> bodyData = {
        'nama': nama,
        'email': email,
        'no_telp': noTelp,
      };

      // Hanya kirim password jika user mengisi kolom password baru
      if (password.isNotEmpty) {
        bodyData['password'] = password;
      }

      // TODO: Sesuaikan endpoint ini dengan rute API UPDATE profil kamu (contoh: /pengguna/update)
      final response = await http.put(
        Uri.parse("$gatewayUrl/pengguna/update"), // Ganti jika rutenya pakai POST atau beda path
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $cleanToken',
        },
        body: json.encode(bodyData),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print("DEBUG SUCCESS: Profil berhasil diupdate via API.");
        return true;
      } else {
        print("DEBUG API ERROR (Update Profil): ${response.statusCode} - ${response.body}");
        return false;
      }
    } catch (e) {
      print("DEBUG EXCEPTION updateProfil: $e");
      return false;
    }
  }
}