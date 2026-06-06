import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'auth_service.dart';

class KonfigurasiPenggunaService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "http://172.16.160.191:3000/api";

  /// Mengambil data nama untuk ditampilkan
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

  /// Langsung mengubah password tanpa cek password lama (Sesuai API backend)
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
        body: json.encode({
          'password': newPassword,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else {
        print("DEBUG API ERROR (Change Password): ${response.body}");
        return false;
      }
    } catch (e) {
      print("ERROR changePassword: $e");
      return false;
    }
  }
}