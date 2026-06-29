import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
class JasaService {
  final String _baseUrl = dotenv.env['GATEWAY_URL'] ?? "";

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer ${token.replaceAll('"', '').trim()}',
        'Accept': 'application/json',
      };

  String get _baseUrlClean {
    if (_baseUrl.endsWith('/')) return _baseUrl.substring(0, _baseUrl.length - 1);
    return _baseUrl;
  }

  // GET cabang milik owner yang login melalui API Gateway
  Future<List<Map<String, dynamic>>> getCabangOwner() async {
    try {
      final token = await _getToken();
      if (token == null) return [];

      final idOwner = AuthService.currentUserProfile?['id_user']?.toString();
      if (idOwner == null) return [];

      // Memanggil endpoint API Gateway spesifik owner agar tidak terfilter status_approval (seperti di endpoint /cabang utama)
      final response = await http.get(Uri.parse('$_baseUrlClean/cabang/owner/$idOwner'), headers: _headers(token));

      if (response.statusCode == 200) {
        final dynamic decoded = json.decode(response.body);
        List<dynamic> data = [];
        
        // Mengolah data mentah dari API Gateway (di endpoint owner/:id format responsenya { data: [...] } atau { status: 'success', data: [...] })
        if (decoded is Map && decoded.containsKey('data')) {
          data = decoded['data'] ?? [];
        } else if (decoded is List) {
          data = decoded;
        }

        return data.map((e) => Map<String, dynamic>.from(e)).toList();
      }
      return [];
    } catch (e) {
      debugPrint('ERROR getCabangOwner (API Gateway): $e');
      return [];
    }
  }

  // GET semua katalog jasa
  Future<List<dynamic>> getKatalogJasa() async {
    try {
      final token = await _getToken();
      if (token == null) return [];

      final response = await http.get(Uri.parse('$_baseUrlClean/katalog-jasa'), headers: _headers(token));

      if (response.statusCode == 200) {
        final dynamic decoded = json.decode(response.body);
        if (decoded is Map && decoded.containsKey('data')) return decoded['data'] ?? [];
        return decoded ?? [];
      }
      return [];
    } catch (e) {
      debugPrint('ERROR getKatalogJasa: $e');
      return [];
    }
  }

  // GET detail katalog jasa (statistik & review)
  Future<Map<String, dynamic>?> getDetailKatalogJasa(String idJasa) async {
    try {
      final token = await _getToken();
      if (token == null) return null;

      final response = await http.get(Uri.parse('$_baseUrlClean/katalog-jasa/$idJasa/detail'), headers: _headers(token));
      if (response.statusCode == 200) return json.decode(response.body);
      return null;
    } catch (e) {
      debugPrint('ERROR getDetailKatalogJasa: $e');
      return null;
    }
  }

  // =======================================================
  // LOGIKA SEMUA CABANG (ADD, EDIT, DELETE, STATUS)
  // =======================================================

  // POST tambah jasa ke SEMUA cabang
  Future<bool> createKatalogJasaSemuaCabang({
    required List<String> idCabangList,
    required String namaLayanan,
    required String estimasiHarga,
    required String deskripsi,
    required String statusJasa,
    required String garansi,
    required Uint8List gambarBytes,
    required String gambarName,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) return false;

      bool semuaBerhasil = true;

      for (final idCabang in idCabangList) {
        final request = http.MultipartRequest('POST', Uri.parse('$_baseUrlClean/katalog-jasa'));
        request.headers.addAll(_headers(token));
        
        request.fields['id_cabang'] = idCabang;
        request.fields['nama_layanan'] = namaLayanan;
        request.fields['estimasi_harga'] = estimasiHarga;
        request.fields['deskripsi'] = deskripsi;
        request.fields['status_jasa'] = statusJasa;
        request.fields['garansi'] = garansi;
        request.files.add(http.MultipartFile.fromBytes('gambar', gambarBytes, filename: gambarName));

        final streamedResponse = await request.send();
        if (streamedResponse.statusCode != 200 && streamedResponse.statusCode != 201) {
          semuaBerhasil = false;
        }
      }
      return semuaBerhasil;
    } catch (e) {
      debugPrint('EXCEPTION createKatalogJasaSemuaCabang: $e');
      return false;
    }
  }

  // PATCH update jasa di SEMUA cabang
  Future<bool> updateKatalogJasaSemuaCabang({
    required String idKatalogJasaUtama,
    required List<String> idCabangList,
    required String namaLayananLama,
    required String namaLayanan,
    required String estimasiHarga,
    required String deskripsi,
    required String statusJasa,
    required String garansi,
    Uint8List? gambarBytes,
    String? gambarName,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) return false;

      final semuaJasa = await getKatalogJasa();
      final String searchName = namaLayananLama.trim().toLowerCase();
      
      final Set<String> idSet = {};
      if (idKatalogJasaUtama.isNotEmpty) idSet.add(idKatalogJasaUtama);

      for (var j in semuaJasa) {
        final String currentName = (j['nama_layanan'] ?? "").toString().trim().toLowerCase();
        final String currentCabangId = (j['id_cabang'] ?? j['cabang_id'] ?? "").toString();
        
        if (currentName == searchName && idCabangList.contains(currentCabangId)) {
          final String idJasa = (j['id_katalog_jasa'] ?? j['id_jasa'] ?? j['id'] ?? "").toString();
          if (idJasa.isNotEmpty) idSet.add(idJasa);
        }
      }

      bool semuaBerhasil = true;

      for (final idJasa in idSet) {
        final request = http.MultipartRequest('PATCH', Uri.parse('$_baseUrlClean/katalog-jasa/$idJasa'));
        request.headers.addAll(_headers(token));
        
        request.fields['nama_layanan'] = namaLayanan;
        request.fields['estimasi_harga'] = estimasiHarga;
        request.fields['deskripsi'] = deskripsi;
        request.fields['status_jasa'] = statusJasa;
        request.fields['garansi'] = garansi;

        if (gambarBytes != null && gambarName != null) {
          request.files.add(http.MultipartFile.fromBytes('gambar', gambarBytes, filename: gambarName));
        }

        final streamedResponse = await request.send();
        if (streamedResponse.statusCode != 200 && streamedResponse.statusCode != 201) {
          semuaBerhasil = false;
        }
      }
      return semuaBerhasil;
    } catch (e) {
      debugPrint('EXCEPTION updateKatalogJasaSemuaCabang: $e');
      return false;
    }
  }

  // DELETE hapus jasa di SEMUA cabang
  Future<bool> deleteKatalogJasaSemuaCabang({
    required String idKatalogJasaUtama,
    required List<String> idCabangList,
    required String namaLayanan,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) return false;

      // Jika list cabang kosong, coba fetch otomatis agar lebih aman
      List<String> validCabangIds = idCabangList;
      if (validCabangIds.isEmpty) {
        final branches = await getCabangOwner();
        validCabangIds = branches.map((b) => (b['id'] ?? b['id_cabang'] ?? '').toString()).where((id) => id.isNotEmpty).toList();
      }

      final semuaJasa = await getKatalogJasa();
      final String searchName = namaLayanan.trim().toLowerCase();
      
      final Set<String> idSet = {};
      if (idKatalogJasaUtama.isNotEmpty) idSet.add(idKatalogJasaUtama);

      debugPrint('DEBUG: Deleting "$namaLayanan" from ${validCabangIds.length} branches');

      for (var j in semuaJasa) {
        final String currentName = (j['nama_layanan'] ?? "").toString().trim().toLowerCase();
        final String currentCabangId = (j['id_cabang'] ?? j['cabang_id'] ?? j['id'] ?? "").toString();
        
        if (currentName == searchName && validCabangIds.contains(currentCabangId)) {
          final String idJasa = (j['id_katalog_jasa'] ?? j['id_jasa'] ?? j['id'] ?? "").toString();
          if (idJasa.isNotEmpty) {
            idSet.add(idJasa);
          }
        }
      }

      if (idSet.isEmpty) {
        debugPrint('ERROR: No matching Jasa found to delete for "$namaLayanan"');
        return false; 
      }

      debugPrint('DEBUG: Found ${idSet.length} items to delete');

      bool semuaBerhasil = true;
      for (final idJasa in idSet) {
        final response = await http.delete(Uri.parse('$_baseUrlClean/katalog-jasa/$idJasa'), headers: _headers(token));
        if (response.statusCode != 200 && response.statusCode != 204) {
          debugPrint('DEBUG: FAILED DELETE for ID $idJasa. Status: ${response.statusCode}');
          semuaBerhasil = false;
        }
      }
      
      return semuaBerhasil;
    } catch (e) {
      debugPrint('EXCEPTION deleteKatalogJasaSemuaCabang: $e');
      return false;
    }
  }

  // UPDATE STATUS Jasa di SEMUA cabang (saat toggle switch di detail)
  Future<bool> updateStatusJasaSemuaCabang({
    required String idKatalogJasaUtama,
    required List<String> idCabangList,
    required String namaLayanan,
    required bool status,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) return false;

      final semuaJasa = await getKatalogJasa();
      final String searchName = namaLayanan.trim().toLowerCase();
      
      final Set<String> idSet = {};
      if (idKatalogJasaUtama.isNotEmpty) idSet.add(idKatalogJasaUtama);

      for (var j in semuaJasa) {
        final String currentName = (j['nama_layanan'] ?? "").toString().trim().toLowerCase();
        final String currentCabangId = (j['id_cabang'] ?? j['cabang_id'] ?? "").toString();
        
        if (currentName == searchName && idCabangList.contains(currentCabangId)) {
          final String idJasa = (j['id_katalog_jasa'] ?? j['id_jasa'] ?? j['id'] ?? "").toString();
          if (idJasa.isNotEmpty) idSet.add(idJasa);
        }
      }

      bool semuaBerhasil = true;
      final headers = _headers(token);
      headers['Content-Type'] = 'application/json';

      for (final idJasa in idSet) {
        final response = await http.patch(
          Uri.parse('$_baseUrlClean/katalog-jasa/$idJasa'),
          headers: headers,
          body: json.encode({'status_jasa': status ? 'aktif' : 'nonaktif'}),
        );
        if (response.statusCode != 200 && response.statusCode != 201) semuaBerhasil = false;
      }
      return semuaBerhasil;
    } catch (e) {
      debugPrint('ERROR updateStatusJasaSemuaCabang: $e');
      return false;
    }
  }
}