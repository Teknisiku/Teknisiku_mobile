import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:teknisiku/service/auth_service.dart';

class JasaService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  // ============================
  // GET ALL CABANG (Untuk Filter Dropdown)
  // ============================
  Future<List<dynamic>> getAllCabang() async {
    final token = AuthService.accessToken;
    if (token == null) return [];

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/cabang"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        // Jika response dibungkus dalam "data", ambil "data"-nya
        if (decoded is Map && decoded.containsKey('data')) {
          return decoded['data'] ?? [];
        }
        return decoded ?? [];
      } else {
        debugPrint("DEBUG: getAllCabang failed ${response.statusCode}");
        return [];
      }
    } catch (e) {
      debugPrint("DEBUG ERROR getAllCabang: $e");
    }
    return [];
  }

  // ============================
  // GET ALL KATALOG JASA
  // ============================
  Future<List<dynamic>> getKatalogJasa() async {
    final token = AuthService.accessToken;
    if (token == null) return [];

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/katalog-jasa"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        return json.decode(response.body) ?? [];
      } else {
        debugPrint("DEBUG: getKatalogJasa failed ${response.statusCode}: ${response.body}");
        return [];
      }
    } catch (e) {
      debugPrint("DEBUG ERROR getKatalogJasa: $e");
    }
    return [];
  }

  // ============================
  // CREATE KATALOG JASA
  // ============================
  Future<Map<String, dynamic>?> createKatalogJasa({
    required String idCabang,
    required String namaLayanan,
    required String estimasiHarga,
    required String deskripsi,
    required String statusJasa,
    required String garansi,
    required Uint8List gambarBytes,
    required String gambarName,
  }) async {
    final token = AuthService.accessToken;
    if (token == null) return null;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse("$gatewayUrl/katalog-jasa"),
      );

      request.headers['Authorization'] = 'Bearer $cleanToken';
      request.fields['id_cabang'] = idCabang;
      request.fields['nama_layanan'] = namaLayanan;
      request.fields['estimasi_harga'] = estimasiHarga;
      request.fields['deskripsi'] = deskripsi;
      request.fields['status_jasa'] = statusJasa;
      request.fields['garansi'] = garansi;

      request.files.add(
        http.MultipartFile.fromBytes(
          'gambar',
          gambarBytes,
          filename: gambarName,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = json.decode(response.body);
        dynamic data = decoded['data'] ?? decoded;

        if (data is List && data.isNotEmpty) {
          return Map<String, dynamic>.from(data[0]);
        } else if (data is Map) {
          return Map<String, dynamic>.from(data);
        }
        return null;
      }
    } catch (e) {
      debugPrint("DEBUG ERROR createKatalogJasa: $e");
    }
    return null;
  }

  // ============================
  // UPDATE KATALOG JASA
  // ============================
  Future<Map<String, dynamic>?> updateKatalogJasa({
    required String idKatalogJasa,
    required String namaLayanan,
    required String estimasiHarga,
    required String deskripsi,
    required String statusJasa,
    required String garansi,
    Uint8List? gambarBytes,
    String? gambarName,
  }) async {
    final token = AuthService.accessToken;
    if (token == null) return null;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final request = http.MultipartRequest(
        'POST', 
        Uri.parse("$gatewayUrl/katalog-jasa/$idKatalogJasa?_method=PATCH"),
      );

      request.headers['Authorization'] = 'Bearer $cleanToken';
      request.fields['nama_layanan'] = namaLayanan;
      request.fields['estimasi_harga'] = estimasiHarga;
      request.fields['deskripsi'] = deskripsi;
      request.fields['status_jasa'] = statusJasa;
      request.fields['garansi'] = garansi;

      if (gambarBytes != null && gambarName != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'gambar',
            gambarBytes,
            filename: gambarName,
          ),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = json.decode(response.body);
        dynamic data = decoded['data'] ?? decoded;

        if (data is List && data.isNotEmpty) {
          return Map<String, dynamic>.from(data[0]);
        } else if (data is Map) {
          return Map<String, dynamic>.from(data);
        }
        return null;
      }
    } catch (e) {
      debugPrint("DEBUG ERROR updateKatalogJasa: $e");
    }
    return null;
  }

  // ============================
  // DELETE KATALOG JASA
  // ============================
  Future<bool> deleteKatalogJasa(String idKatalogJasa) async {
    final token = AuthService.accessToken;
    if (token == null) return false;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.delete(
        Uri.parse("$gatewayUrl/katalog-jasa/$idKatalogJasa"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        return true;
      }
    } catch (e) {
      debugPrint("DEBUG ERROR deleteKatalogJasa: $e");
    }
    return false;
  }
}