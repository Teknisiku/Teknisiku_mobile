import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import 'package:teknisiku/pages/user/toko_lengkap.dart';

class TokoLengkapService {
  static final TokoLengkapService _instance =
      TokoLengkapService._internal();

  factory TokoLengkapService() => _instance;

  TokoLengkapService._internal();

  final String gatewayUrl = "http://192.168.18.175:3000/api";

  Future<List<Map<String, dynamic>>> getAllCabang() async {
    try {
      final String? token = AuthService.accessToken;

      if (token == null) {
        print("Token tidak ditemukan");
        return [];
      }

      final cleanToken = token.replaceAll('"', '').trim();

      final response = await http.get(
        Uri.parse("$gatewayUrl/cabang"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $cleanToken',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> rawData = json.decode(response.body);

        return rawData
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }

      return [];
    } catch (e) {
      print("ERROR TOKO LENGKAP: $e");
      return [];
    }
  }
}