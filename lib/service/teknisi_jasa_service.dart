import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:teknisiku/service/auth_service.dart'; 

class TeknisiJasaService {
  final String _baseUrl = dotenv.env['GATEWAY_URL'] ?? "";
  final _supabase = Supabase.instance.client;

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  String get _baseUrlClean {
    if (_baseUrl.endsWith('/')) return _baseUrl.substring(0, _baseUrl.length - 1);
    return _baseUrl;
  }

  // GET data jasa khusus cabang tempat teknisi bekerja
  Future<List<dynamic>> getJasaTeknisi() async {
    try {
      debugPrint("DEBUG: Memulai getJasaTeknisi...");
      final token = await _getToken();
      if (token == null) {
        debugPrint("DEBUG ERROR: Token tidak ditemukan.");
        return [];
      }
      final cleanToken = token.replaceAll('"', '').trim();

      // 1. Ambil id_user
      final profile = AuthService.currentUserProfile;
      final idUser = profile?['id_user']?.toString() ?? 
                     profile?['id']?.toString();

      if (idUser == null) {
        debugPrint("DEBUG ERROR: ID User tidak ditemukan di profil.");
        return [];
      }
      final cleanIdUser = idUser.replaceAll('"', '').trim();
      debugPrint("DEBUG: Clean ID User: $cleanIdUser");

      // 2. Ambil id_cabang teknisi
      var rawIdCabang = profile?['id_cabang']?.toString() ?? 
                        profile?['cabang_id']?.toString();

      // Fallback 1: Gateway
      if (rawIdCabang == null || rawIdCabang.isEmpty) {
        debugPrint("DEBUG INFO: Mencari id_cabang di Gateway...");
        final responseTeknisi = await http.get(
          Uri.parse('$_baseUrlClean/teknisi'),
          headers: {'Authorization': 'Bearer $cleanToken', 'Accept': 'application/json'}
        );

        if (responseTeknisi.statusCode == 200) {
          final decoded = json.decode(responseTeknisi.body);
          List<dynamic> allTeknisi = (decoded is Map) ? (decoded['data'] ?? []) : (decoded ?? []);
          final myData = allTeknisi.firstWhere(
            (t) => (t['id_user'] ?? t['user_id'] ?? '').toString().replaceAll('"', '').trim().toLowerCase() == cleanIdUser.toLowerCase(),
            orElse: () => null
          );
          if (myData != null) {
            rawIdCabang = (myData['id_cabang'] ?? myData['cabang_id'])?.toString();
            debugPrint("DEBUG: Ketemu di Gateway: $rawIdCabang");
          }
        }
      }

      // Fallback 2: Supabase Direct
      if (rawIdCabang == null || rawIdCabang.isEmpty) {
        debugPrint("DEBUG INFO: Mencari id_cabang di Supabase...");
        final res = await _supabase.from('teknisi').select('id_cabang').eq('id_user', cleanIdUser).maybeSingle();
        if (res != null) {
          rawIdCabang = res['id_cabang']?.toString();
          debugPrint("DEBUG: Ketemu di Supabase: $rawIdCabang");
        }
      }

      if (rawIdCabang == null || rawIdCabang.isEmpty) {
        debugPrint("DEBUG ERROR: id_cabang TIDAK DITEMUKAN.");
        return [];
      }

      final String idCabangTarget = rawIdCabang.replaceAll('"', '').trim().toLowerCase();
      
      // Update cache
      if (AuthService.currentUserProfile != null) {
        AuthService.currentUserProfile!['id_cabang'] = idCabangTarget;
      }

      // 3. Ambil Jasa
      final responseJasa = await http.get(
        Uri.parse('$_baseUrlClean/katalog-jasa'), 
        headers: {'Authorization': 'Bearer $cleanToken', 'Accept': 'application/json'}
      );

      if (responseJasa.statusCode == 200) {
        final dynamic decodedJasa = json.decode(responseJasa.body);
        List<dynamic> allJasa = (decodedJasa is Map) ? (decodedJasa['data'] ?? []) : (decodedJasa ?? []);

        debugPrint("DEBUG: Total Katalog: ${allJasa.length}. Memulai filtering untuk Cabang: $idCabangTarget");
        
        if (allJasa.isNotEmpty) {
          debugPrint("DEBUG: Contoh Key Jasa 1: ${allJasa.first.keys.toList()}");
        }

        // 4. Filter
        final filteredJasa = allJasa.where((jasa) {
          final String idCabangJasa = (jasa['id_cabang'] ?? jasa['cabang_id'] ?? '').toString().replaceAll('"', '').trim().toLowerCase();
          return idCabangJasa == idCabangTarget;
        }).toList();

        debugPrint("DEBUG SUCCESS: Berhasil filter ${filteredJasa.length} jasa.");
        return filteredJasa;
      }
      return [];
    } catch (e) {
      debugPrint('DEBUG EXCEPTION: $e');
      return [];
    }
  }
}
