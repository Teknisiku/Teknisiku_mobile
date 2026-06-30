import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class DaftarCabangService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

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