import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class DetailTokoService {
  static final DetailTokoService _instance = DetailTokoService._internal();
  factory DetailTokoService() => _instance;
  DetailTokoService._internal();

  // Konfigurasi API Gateway & Supabase Client
  // final String gatewayUrl = "http://192.168.1.6:3000/api";
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  final _supabase = Supabase.instance.client;

  /// Helper untuk menyusun HTTP Headers Authentication Bearer Token
  Map<String, String>? _authHeaders() {
    final String? token = AuthService.accessToken;
    if (token == null) return null;
    final cleanToken = token.replaceAll('"', '').trim();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $cleanToken',
    };
  }

  /// AMBIL DETAIL DATA TOKO (Logo, Nama, Deskripsi) LANGSUNG DARI SUPABASE
  Future<Map<String, dynamic>?> getTokoDetail(String idToko) async {
    try {
      if (idToko.isEmpty) return null;
      
      debugPrint("DEBUG SUPABASE [getTokoDetail]: Menarik profil toko untuk ID -> $idToko");
      final response = await _supabase
          .from('toko')
          .select()
          .eq('id_toko', idToko.trim())
          .maybeSingle();

      if (response != null) {
        return Map<String, dynamic>.from(response);
      }
      return null;
    } catch (e) {
      debugPrint("DEBUG EXCEPTION getTokoDetail: $e");
      return null;
    }
  }

  /// AMBIL SEMUA DAFTAR CABANG BERDASARKAN id_toko LEWAT API GATEWAY
  Future<List<Map<String, dynamic>>> getCabangListByToko(String idToko) async {
    try {
      final headers = _authHeaders();
      if (headers == null) {
        debugPrint("DEBUG ERROR [getCabangListByToko]: Token auth bernilai NULL");
        return [];
      }

      final urlTarget = "$gatewayUrl/cabang?id_toko=${idToko.trim()}";
      debugPrint("DEBUG URL [getCabangListByToko]: Menembak ke -> $urlTarget");

      final response = await http.get(
        Uri.parse(urlTarget),
        headers: headers,
      ).timeout(const Duration(seconds: 10));

      debugPrint("DEBUG HTTP STATUS [getCabangListByToko]: ${response.statusCode}");

      if (response.statusCode == 200) {
        final rawData = json.decode(response.body);
        if (rawData is! List) {
          debugPrint("DEBUG WARNING [getCabangListByToko]: Response body bukan merupakan JSON List.");
          return [];
        }

        final List<Map<String, dynamic>> filtered = [];
        final String targetIdToko = idToko.trim().toLowerCase();
        
        for (var item in rawData) {
          if (item is Map) {
            final String currentIdToko = (item['id_toko'] ?? '').toString().trim().toLowerCase();
            final bool isMatch = currentIdToko == targetIdToko;
            
            if (isMatch) {
              filtered.add(Map<String, dynamic>.from(item));
            }
          }
        }

        debugPrint("DEBUG LOG HASIL FILTER: Mengembalikan ${filtered.length} cabang cocok dari total ${rawData.length} data.");
        return filtered;
      }
      
      debugPrint("DEBUG API ERROR getCabangListByToko: ${response.statusCode} - ${response.body}");
      return [];
    } catch (e) {
      debugPrint("DEBUG EXCEPTION getCabangListByToko: $e");
      return [];
    }
  }

  // ─── INTEGRASI TABEL FAVORIT_CABANG ───────────────────────────────────

  /// Cek status apakah cabang tertentu difavoritkan user
  Future<bool> isFavorit(String idCabang) async {
    try {
      final idUser = AuthService.currentUserProfile?['id_user'];
      if (idUser == null) return false;

      final response = await _supabase
          .from('favorit_cabang') 
          .select('id')
          .eq('id_user', idUser)
          .eq('id_cabang', idCabang.trim()) 
          .maybeSingle();

      return response != null;
    } catch (e) {
      debugPrint("DEBUG EXCEPTION isFavorit: $e");
      return false;
    }
  }

  /// Toggle favorit cabang (Insert / Delete)
  Future<bool> toggleFavorit(String idCabang) async {
    try {
      final idUser = AuthService.currentUserProfile?['id_user'];
      if (idUser == null) return false;

      final existing = await _supabase
          .from('favorit_cabang')
          .select('id')
          .eq('id_user', idUser)
          .eq('id_cabang', idCabang.trim())
          .maybeSingle();

      if (existing != null) {
        await _supabase
            .from('favorit_cabang')
            .delete()
            .eq('id_user', idUser)
            .eq('id_cabang', idCabang.trim());
        return false;
      } else {
        await _supabase.from('favorit_cabang').insert({
          'id_user': idUser,
          'id_cabang': idCabang.trim(),
        });
        return true;
      }
    } catch (e) {
      debugPrint("DEBUG EXCEPTION toggleFavorit: $e");
      return false;
    }
  }

  /// Ambil seluruh id_cabang yang difavoritkan oleh user aktif
  Future<Set<String>> getFavoritIds() async {
    try {
      final idUser = AuthService.currentUserProfile?['id_user'];
      if (idUser == null) return {};

      final response = await _supabase
          .from('favorit_cabang')
          .select('id_cabang')
          .eq('id_user', idUser);

      if (response is List) {
        return response
            .map((item) => item['id_cabang'].toString().trim())
            .toSet();
      }
      return {};
    } catch (e) {
      debugPrint("DEBUG EXCEPTION getFavoritIds: $e");
      return {};
    }
  }
}