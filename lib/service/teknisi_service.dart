import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:teknisiku/service/auth_service.dart';

class TeknisiService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  Future<List<dynamic>> getCabangByOwner(String ownerId) async {
    final token = AuthService.accessToken;
    if (token == null) return [];

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/cabang/owner/$ownerId"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        return decoded['data'] ?? [];
      }
    } catch (e) {
      debugPrint("DEBUG ERROR getCabangByOwner: $e");
    }
    return [];
  }

  Future<List<dynamic>> getAllTeknisi() async {
    final token = AuthService.accessToken;
    if (token == null) return [];

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/teknisi"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        return json.decode(response.body) ?? [];
      }
    } catch (e) {
      debugPrint("DEBUG ERROR getAllTeknisi: $e");
    }
    return [];
  }

  Future<bool> updateTeknisi(String idTeknisi, Map<String, dynamic> data) async {
    final token = AuthService.accessToken;
    if (token == null) return false;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.patch(
        Uri.parse("$gatewayUrl/teknisi/$idTeknisi"),
        headers: {
          'Authorization': 'Bearer $cleanToken',
          'Content-Type': 'application/json',
        },
        body: json.encode(data),
      );

      return response.statusCode == 200;
    } catch (e) {
      debugPrint("DEBUG ERROR updateTeknisi: $e");
    }
    return false;
  }

  Future<bool> deleteTeknisi(String idTeknisi) async {
    final token = AuthService.accessToken;
    if (token == null) return false;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.delete(
        Uri.parse("$gatewayUrl/teknisi/$idTeknisi"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      return response.statusCode == 200;
    } catch (e) {
      debugPrint("DEBUG ERROR deleteTeknisi: $e");
    }
    return false;
  }
}
