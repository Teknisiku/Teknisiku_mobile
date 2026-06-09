import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:teknisiku/service/auth_service.dart';

class JasaService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  // ============================
  // GET ALL CABANG (Filter by Owner)
  // ============================
  Future<List<dynamic>> getAllCabang() async {
    final token = AuthService.accessToken;
    if (token == null) return [];

    final idOwner = AuthService.currentUserProfile?['id_user']?.toString();
    if (idOwner == null) {
      debugPrint("DEBUG ERROR: id_user (idOwner) null");
      return [];
    }

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/cabang"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        List<dynamic> list = [];
        if (decoded is Map && decoded.containsKey('data')) {
          list = decoded['data'] ?? [];
        } else if (decoded is List) {
          list = decoded;
        }
        
        // Filter: Hanya ambil cabang yang id_owner-nya sama dengan user yang login
        return list.where((c) => c['id_owner']?.toString() == idOwner).toList();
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
  // GET ALL KATALOG JASA (Filter by Owner's Branches)
  // ============================
  Future<List<dynamic>> getKatalogJasa() async {
    final token = AuthService.accessToken;
    if (token == null) return [];

    final idOwner = AuthService.currentUserProfile?['id_user']?.toString();
    if (idOwner == null) return [];

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      
      // Step 1: Ambil semua cabang milik owner ini
      final ownerBranches = await getAllCabang();
      final List<String> ownerBranchIds = ownerBranches
          .map((c) => c['id_cabang'].toString())
          .toList();

      if (ownerBranchIds.isEmpty) return [];

      // Step 2: Ambil semua katalog jasa
      final response = await http.get(
        Uri.parse("$gatewayUrl/katalog-jasa"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> allJasa = json.decode(response.body) ?? [];
        // Step 3: Filter jasa yang id_cabang-nya termasuk milik owner
        return allJasa.where((jasa) {
          return ownerBranchIds.contains(jasa['id_cabang']?.toString());
        }).toList();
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
    required String idCabang,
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
      request.headers['Accept'] = 'application/json';
      request.fields['_method'] = 'PATCH';
      request.fields['id_cabang'] = idCabang;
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

      debugPrint("DEBUG: updateKatalogJasa status: ${response.statusCode}");
      debugPrint("DEBUG: updateKatalogJasa body: ${response.body}");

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
        headers: {
          'Authorization': 'Bearer $cleanToken',
          'Accept': 'application/json',
        },
      );

      debugPrint("DEBUG: deleteKatalogJasa status: ${response.statusCode}");
      debugPrint("DEBUG: deleteKatalogJasa body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      }
    } catch (e) {
      debugPrint("DEBUG ERROR deleteKatalogJasa: $e");
    }
    return false;
  }
}