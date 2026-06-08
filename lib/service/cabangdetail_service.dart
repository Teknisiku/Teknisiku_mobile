import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:teknisiku/service/auth_service.dart';

class CabangDetailService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  // Mengambil detail cabang, statistik, dan review
  Future<Map<String, dynamic>?> getDetailCabang(String idCabang) async {
    final token = AuthService.accessToken;
    if (token == null) return null;
    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(Uri.parse("$gatewayUrl/cabang/$idCabang/detail"), headers: {'Authorization': 'Bearer $cleanToken'});
      if (response.statusCode == 200) return json.decode(response.body);
    } catch (e) { debugPrint("DEBUG ERROR getDetailCabang: $e"); }
    return null;
  }

  // Update status toko (khusus untuk detail)
  Future<bool> updateStatusToko(String idCabang, bool status) async {
    final token = AuthService.accessToken;
    if (token == null) return false;
    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.patch(
        Uri.parse("$gatewayUrl/cabang/$idCabang/status"),
        headers: {'Authorization': 'Bearer $cleanToken', 'Content-Type': 'application/json'},
        body: json.encode({'status_toko': status}),
      );
      return response.statusCode == 200;
    } catch (e) { debugPrint("DEBUG ERROR updateStatusToko: $e"); }
    return false;
  }
}