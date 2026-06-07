import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';

class KonfigurasiPenggunaService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  Future<Map<String, dynamic>?> getProfilAktif() async {
    try {
      final token = AuthService.accessToken;
      if (token == null) return null;

      final response = await http.get(
        Uri.parse("$gatewayUrl/user/profile"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${token.replaceAll('"', '').trim()}',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['data'] ?? data['user'] ?? data;
      }
      return null;
    } catch (e) {
      print("ERROR getProfilAktif: $e");
      return null;
    }
  }

  // Fungsi untuk update No Telp (Multipart)
  Future<bool> updateProfil({required String noTelp, String? nama}) async {
    try {
      final token = AuthService.accessToken;
      if (token == null) return false;

      var request = http.MultipartRequest('POST', Uri.parse("$gatewayUrl/user/profile"));
      request.headers['Authorization'] = 'Bearer ${token.replaceAll('"', '').trim()}';
      
      request.fields['nama'] = nama ?? AuthService.currentUserProfile?['nama'] ?? 'User';
      request.fields['no_telp'] = noTelp; 

      var response = await request.send();
      
      if (response.statusCode == 200) {
        // Update global cache
        AuthService.currentUserProfile = {
          ...?AuthService.currentUserProfile,
          'nama': nama ?? AuthService.currentUserProfile?['nama'],
          'no_telp': noTelp,
        };
        await saveProfileToLocal(AuthService.currentUserProfile!);
        return true;
      }
      return false;
    } catch (e) {
      print("ERROR updateProfil: $e");
      return false;
    }
  }

  // Fungsi untuk simpan ke SharedPreferences
  Future<void> saveProfileToLocal(Map<String, dynamic> profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_profile', json.encode(profile));
    } catch (e) {
      print("ERROR saveProfileToLocal: $e");
    }
  }

  // Fungsi untuk update Password
  Future<bool> changePassword(String newPassword) async {
    try {
      final token = AuthService.accessToken;
      if (token == null) return false;

      final response = await http.post(
        Uri.parse("$gatewayUrl/user/change-password"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${token.replaceAll('"', '').trim()}',
        },
        body: json.encode({'password': newPassword}),
      );
      return response.statusCode == 200;
    } catch (e) {
      print("ERROR changePassword: $e");
      return false;
    }
  }
}