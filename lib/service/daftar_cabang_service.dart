import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class DaftarCabangService {
  final String gatewayUrl = "http://192.168.18.175:3000/api";

  Future<List<Map<String, dynamic>>> getAllCabang() async {
    try {
      final token = AuthService.accessToken;

      if (token == null) {
        return [];
      }

      final response = await http.get(
        Uri.parse("$gatewayUrl/cabang"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${token.replaceAll('"', '').trim()}',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);

        return data
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }

      return [];
    } catch (e) {
      return [];
    }
  }
}