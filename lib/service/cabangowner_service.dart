import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:teknisiku/service/auth_service.dart';

class CabangOwnerService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  Future<List<dynamic>> getDaftarCabang({String? searchQuery}) async {
    final token = AuthService.accessToken;
    if (token == null) return [];
    try {
      final cleanToken = token.replaceAll('"', '').trim();
      String url = "$gatewayUrl/cabang";
      if (searchQuery != null && searchQuery.isNotEmpty) url += "?search=$searchQuery";
      final response = await http.get(Uri.parse(url), headers: {'Authorization': 'Bearer $cleanToken'});
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        return decoded is List ? decoded : (decoded['data'] ?? []);
      }
    } catch (e) { debugPrint("DEBUG ERROR getDaftarCabang: $e"); }
    return [];
  }
}