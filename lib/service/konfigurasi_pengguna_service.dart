import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class KonfigurasiPenggunaService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  /// Mengambil data profil saat ini (Nama dan No Telp)
  Future<Map<String, dynamic>?> getProfilAktif() async {
    try {
      final token = AuthService.accessToken;
      if (token == null) return null;

      final response = await http.get(
        Uri.parse("$gatewayUrl/pengguna/profil"), // Endpoint untuk get data profil
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${token.replaceAll('"', '').trim()}',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['data'] ?? data; 
      }
      return null;
    } catch (e) {
      print("DEBUG EXCEPTION getProfilAktif: $e");
      return null;
    }
  }

  /// Mengirim data update (No Telp dan Password)
  Future<bool> updateProfil({
    required String noTelp,
    String? oldPassword,
    String? newPassword,
  }) async {
    try {
      final token = AuthService.accessToken;
      if (token == null) return false;

      // Payload dasar (update nomor telepon)
      Map<String, dynamic> bodyData = {
        'no_telp': noTelp,
      };

      // Jika password diisi, tambahkan ke payload
      if (oldPassword != null && oldPassword.isNotEmpty && 
          newPassword != null && newPassword.isNotEmpty) {
        bodyData['password_lama'] = oldPassword; 
        bodyData['password_baru'] = newPassword; 
      }

      final response = await http.put(
        Uri.parse("$gatewayUrl/pengguna/update"), // Endpoint untuk update
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${token.replaceAll('"', '').trim()}',
        },
        body: json.encode(bodyData),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else {
        print("DEBUG API ERROR (Update Profil): ${response.body}");
        return false;
      }
    } catch (e) {
      print("DEBUG EXCEPTION updateProfil: $e");
      return false;
    }
  }
}