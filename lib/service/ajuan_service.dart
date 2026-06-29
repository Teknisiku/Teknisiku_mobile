import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:teknisiku/service/auth_service.dart';

class AjuanService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  Future<Map<String, dynamic>?> createToko({
    required String namaToko,
    required String deskripsi,
    required Uint8List logoBytes,
    required String logoName,
    required Uint8List siupBytes,
    required String siupName,
  }) async {
    final token = AuthService.accessToken;
    if (token == null) return null;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse("$gatewayUrl/toko"),
      );

      request.headers['Authorization'] = 'Bearer $cleanToken';
      request.fields['nama_toko'] = namaToko;
      request.fields['deskripsi'] = deskripsi;

      // Attach Logo
      request.files.add(
        http.MultipartFile.fromBytes(
          'logo_toko',
          logoBytes,
          filename: logoName,
        ),
      );

      // Attach SIUP
      request.files.add(
        http.MultipartFile.fromBytes(
          'surat_izin_usaha',
          siupBytes,
          filename: siupName,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = json.decode(response.body);
        dynamic data = decoded['data'] ?? decoded;
        
        // Handle list response from Supabase insert().select()
        if (data is List && data.isNotEmpty) {
          return Map<String, dynamic>.from(data[0]);
        } else if (data is Map) {
          return Map<String, dynamic>.from(data);
        }
        return null;
      } else {
        debugPrint("DEBUG: createToko failed ${response.statusCode}: ${response.body}");
        return null;
      }
    } catch (e) {
      debugPrint("DEBUG ERROR createToko: $e");
    }
    return null;
  }

  Future<Map<String, dynamic>?> createCabang({
    required String idToko,
    required String idOwner,
    required String namaCabang,
    required String noTelpCabang,
    required String alamatLengkap,
    required String koordinatGps,
    required Uint8List gambarBytes,
    required String gambarName,
  }) async {
    final token = AuthService.accessToken;
    if (token == null) return null;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse("$gatewayUrl/cabang"),
      );

      request.headers['Authorization'] = 'Bearer $cleanToken';
      request.fields['id_toko'] = idToko;
      request.fields['id_owner'] = idOwner;
      request.fields['nama_cabang'] = namaCabang;
      request.fields['no_telp_cabang'] = noTelpCabang;
      request.fields['alamat_lengkap'] = alamatLengkap;
      request.fields['koordinat_gps'] = koordinatGps;
      request.fields['status_approval'] = 'pending';

      // Attach Gambar Cabang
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
      } else {
        debugPrint("DEBUG: createCabang failed ${response.statusCode}: ${response.body}");
        return null;
      }
    } catch (e) {
      debugPrint("DEBUG ERROR createCabang: $e");
    }
    return null;
  }

  Future<List<dynamic>> getAllCabang() async {
    final token = AuthService.accessToken;
    if (token == null) return [];

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/cabang?all=true"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> branches = json.decode(response.body) ?? [];
        return branches.where((b) => b['status_approval'] == 'aktif').toList();
      }
    } catch (e) {
      debugPrint("DEBUG ERROR getAllCabang: $e");
    }
    return [];
  }

  Future<bool> applyTeknisi({
    required String idCabang,
    required String deskripsi,
    required Uint8List ijazahBytes,
    required String ijazahName,
    required Uint8List ktpBytes,
    required String ktpName,
    required Uint8List sertifikatBytes,
    required String sertifikatName,
  }) async {
    final token = AuthService.accessToken;
    if (token == null) return false;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse("$gatewayUrl/teknisi/apply"),
      );

      request.headers['Authorization'] = 'Bearer $cleanToken';
      request.fields['id_cabang'] = idCabang;
      request.fields['deskripsi'] = deskripsi;

      request.files.add(http.MultipartFile.fromBytes('ijazah', ijazahBytes, filename: ijazahName));
      request.files.add(http.MultipartFile.fromBytes('ktp', ktpBytes, filename: ktpName));
      request.files.add(http.MultipartFile.fromBytes('sertifikat', sertifikatBytes, filename: sertifikatName));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 201 || response.statusCode == 200) {
        return true;
      } else {
        debugPrint("DEBUG: applyTeknisi failed ${response.statusCode}: ${response.body}");
        return false;
      }
    } catch (e) {
      debugPrint("DEBUG ERROR applyTeknisi: $e");
    }
    return false;
  }

  Future<Map<String, dynamic>?> getOwnerToko(String idOwner) async {
    final token = AuthService.accessToken;
    if (token == null) return null;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      // First, get the branches of this owner to find the id_toko
      final response = await http.get(
        Uri.parse("$gatewayUrl/cabang/owner/$idOwner"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        final List<dynamic> branches = decoded['data'] ?? [];
        if (branches.isNotEmpty) {
          final idToko = branches[0]['id_toko'];
          
          // Now get the shop details
          final tokoResponse = await http.get(
            Uri.parse("$gatewayUrl/toko"), 
            headers: {'Authorization': 'Bearer $cleanToken'},
          );

          if (tokoResponse.statusCode == 200) {
            final List<dynamic> allToko = json.decode(tokoResponse.body);
            final toko = allToko.firstWhere((t) => t['id_toko'].toString() == idToko.toString(), orElse: () => null);
            return toko;
          }
        }
      }
    } catch (e) {
      debugPrint("DEBUG ERROR getOwnerToko: $e");
    }
    return null;
  }

  Future<Map<String, dynamic>?> updateToko({
    required String idToko,
    required String nama_toko,
    required String deskripsi,
    Uint8List? logoBytes,
    String? logoName,
  }) async {
    final token = AuthService.accessToken;
    if (token == null) return null;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse("$gatewayUrl/toko/$idToko"),
      );

      request.headers['Authorization'] = 'Bearer $cleanToken';
      request.fields['nama_toko'] = nama_toko;
      request.fields['deskripsi'] = deskripsi;

      if (logoBytes != null && logoName != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'logo_toko',
            logoBytes,
            filename: logoName,
          ),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        return decoded['data'];
      }
    } catch (e) {
      debugPrint("DEBUG ERROR updateToko: $e");
    }
    return null;
  }
}
