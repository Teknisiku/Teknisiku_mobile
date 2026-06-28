import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:teknisiku/service/auth_service.dart';

class CabangDetailService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  Future<double?> getAveragePrice(String idCabang, String idKatalogJasa) async {
    final token = AuthService.accessToken;
    if (token == null) return null;
    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/katalog-jasa/$idKatalogJasa/average-price?id_cabang=$idCabang"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );
      if (response.statusCode == 200) {
        debugPrint("DEBUG RESPONSE BODY: ${response.body}");
        final Map<String, dynamic> resData = json.decode(response.body);
        if (resData['average_price'] != null) {
          return double.tryParse(resData['average_price'].toString());
        }
      }
    } catch (e) {
      debugPrint("Error getAveragePrice: $e");
    }
    return null;
  }

  // Mengambil detail cabang, statistik, dan review
  Future<Map<String, dynamic>?> getDetailCabang(String idCabang) async {
    final token = AuthService.accessToken;
    if (token == null) return null;
    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/cabang/$idCabang/detail"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        return (decoded['data'] ?? decoded) as Map<String, dynamic>;
      }
      debugPrint("DEBUG getDetailCabang status: ${response.statusCode} | ${response.body}");
    } catch (e) {
      debugPrint("DEBUG ERROR getDetailCabang: $e");
    }
    return null;
  }

  // Update status toko - Menggunakan POST dan path /update/
  Future<bool> updateStatusToko(String idCabang, bool status) async {
    final token = AuthService.accessToken;
    if (token == null) return false;
    try {
      final cleanToken = token.replaceAll('"', '').trim();

      // Sesuai dengan rute di backend: router.post("/update/:id")
      final response = await http.post(
        Uri.parse("$gatewayUrl/cabang/update/$idCabang"),
        headers: {
          'Authorization': 'Bearer $cleanToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({'status_toko': status}),
      );

      debugPrint("DEBUG RESPONSE CODE: ${response.statusCode}");
      debugPrint("DEBUG RESPONSE BODY: ${response.body}");

      return response.statusCode == 200;
    } catch (e) {
      debugPrint("DEBUG ERROR updateStatusToko: $e");
    }
    return false;
  }

  // ── Update gambar cabang ──
  // Memakai endpoint yang sama dengan updateStatusToko: POST /cabang/update/:id
  // Backend (multer, upload.single("gambar")) membaca file dari field bernama "gambar".
  // Mengembalikan URL gambar baru (dari data.gambar) jika sukses, null jika gagal.
  Future<String?> updateGambarCabang(String idCabang, File imageFile) async {
    final token = AuthService.accessToken;
    if (token == null) return null;
    try {
      final cleanToken = token.replaceAll('"', '').trim();

      final request = http.MultipartRequest(
        'POST',
        Uri.parse("$gatewayUrl/cabang/update/$idCabang"),
      );
      request.headers['Authorization'] = 'Bearer $cleanToken';
      request.files.add(
        await http.MultipartFile.fromPath('gambar', imageFile.path),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      debugPrint("DEBUG updateGambarCabang status: ${response.statusCode}");
      debugPrint("DEBUG updateGambarCabang body: ${response.body}");

      if (response.statusCode == 200) {
        final body = json.decode(response.body) as Map<String, dynamic>;
        final data = body['data'] as Map<String, dynamic>?;
        return data?['gambar'] as String?;
      }
    } catch (e) {
      debugPrint("DEBUG ERROR updateGambarCabang: $e");
    }
    return null;
  }
}