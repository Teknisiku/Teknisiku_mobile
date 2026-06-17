import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:teknisiku/service/auth_service.dart';

class TeknisiKatalogService {
  final String _baseUrl = dotenv.env['GATEWAY_URL'] ?? '';
  final _supabase = Supabase.instance.client;

  String get _baseUrlClean =>
      _baseUrl.endsWith('/')
          ? _baseUrl.substring(0, _baseUrl.length - 1)
          : _baseUrl;

  Future<String?> _getToken() async {
    String? token = AuthService.accessToken;
    if (token != null && token.replaceAll('"', '').trim().isNotEmpty) {
      return token.replaceAll('"', '').trim();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      token = prefs.getString('access_token');
      if (token != null && token.replaceAll('"', '').trim().isNotEmpty) {
        return token.replaceAll('"', '').trim();
      }
    } catch (_) {}
    try {
      final session = _supabase.auth.currentSession;
      if (session?.accessToken != null && session!.accessToken.isNotEmpty) {
        return session.accessToken;
      }
    } catch (_) {}
    debugPrint('❌ _getToken: Token tidak ditemukan');
    return null;
  }

  Map<String, String> _headersJson(String token) => {
        'Authorization': 'Bearer ${token.replaceAll('"', '').trim()}',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  // ── Ambil ID cabang teknisi yang login ───────────────────────
  Future<String?> getIdCabangTeknisi() async {
    try {
      String? idUser =
          AuthService.currentUserProfile?['id_user']?.toString();

      if (idUser == null || idUser.trim().isEmpty || idUser == 'null') {
        idUser = _supabase.auth.currentUser?.id;
      }

      if (idUser == null || idUser.trim().isEmpty) {
        debugPrint('⚠️ getIdCabangTeknisi: Tidak ada user UID aktif');
        return null;
      }

      final result = await _supabase
          .from('teknisi')
          .select('id_cabang')
          .eq('id_user', idUser.trim())
          .maybeSingle();

      if (result == null || result['id_cabang'] == null) {
        debugPrint('⚠️ getIdCabangTeknisi: User tidak terikat cabang');
        return null;
      }

      final String idCabangValid = result['id_cabang'].toString().trim();
      if (idCabangValid.isEmpty || idCabangValid == 'null') return null;

      debugPrint('✅ ID Cabang Teknisi: "$idCabangValid"');
      return idCabangValid;
    } catch (e) {
      debugPrint('ERROR getIdCabangTeknisi: $e');
      return null;
    }
  }

  // ── Ambil produk by cabang (via gateway) ─────────────────────
  Future<List<Map<String, dynamic>>> getProdukByCabang(
      String idCabang) async {
    try {
      final token = await _getToken();
      if (token == null) return [];

      final response = await http.get(
        Uri.parse('$_baseUrlClean/katalog-produk'),
        headers: _headersJson(token),
      );

      if (response.statusCode == 200) {
        final dynamic decoded = json.decode(response.body);
        List<dynamic> data = [];

        if (decoded is List) {
          data = decoded;
        } else if (decoded is Map<String, dynamic>) {
          if (decoded['data'] is List) {
            data = decoded['data'];
          } else if (decoded['original'] is List) {
            data = decoded['original'];
          } else {
            data = [decoded];
          }
        }

        final String cleanTarget =
            idCabang.replaceAll('"', '').trim().toLowerCase();

        return data
            .map((e) => Map<String, dynamic>.from(e as Map))
            .where((p) {
              final String pId = (p['id_cabang'] ?? '')
                  .toString()
                  .replaceAll('"', '')
                  .trim()
                  .toLowerCase();
              return pId == cleanTarget;
            })
            .toList();
      }
      return [];
    } catch (e) {
      debugPrint('ERROR getProdukByCabang: $e');
      return [];
    }
  }

  // ── Ambil gambar dari katalog_produk_gambar ──────────────────
  Future<List<String>> getGambarProduk(String idKatalogProduk) async {
    try {
      final List<dynamic> response = await _supabase
          .from('katalog_produk_gambar')
          .select('url_gambar')
          .eq('id_katalog_produk',
              idKatalogProduk.replaceAll('"', '').trim())
          .order('created_at', ascending: true);

      return response
          .map((e) =>
              (e as Map<String, dynamic>)['url_gambar']?.toString() ?? '')
          .where((url) => url.isNotEmpty)
          .toList();
    } catch (e) {
      debugPrint('ERROR getGambarProduk: $e');
      return [];
    }
  }

  // ── Update stok — langsung ke Supabase (bypass gateway) ──────
  // Gateway PATCH selalu validasi gambar → 400 error.
  // Stok tidak ada hubungannya dengan gambar, jadi aman via Supabase.
  Future<bool> updateStokProduk({
    required String idKatalogProduk,
    required int stokBaru,
  }) async {
    try {
      final cleanId = idKatalogProduk.replaceAll('"', '').trim();

      debugPrint('Supabase UPDATE stok → id: $cleanId, stok: $stokBaru');

      await _supabase
          .from('katalog_produk')
          .update({'stok': stokBaru})
          .eq('id_katalog_produk', cleanId);

      debugPrint('✅ updateStok berhasil');
      return true;
    } catch (e) {
      debugPrint('ERROR updateStokProduk: $e');
      return false;
    }
  }

  // Bridge alias
  Future<bool> updateStok(String idKatalogProduk, int stokBaru) async {
    return updateStokProduk(
      idKatalogProduk: idKatalogProduk,
      stokBaru: stokBaru,
    );
  }

  // ── Update status aktif/nonaktif — langsung ke Supabase ──────
  // Gateway PATCH selalu validasi gambar → 400 error.
  // Status tidak ada hubungannya dengan gambar, aman via Supabase.
  // Scope: hanya id_katalog_produk ini (cabang teknisi ini saja).
  Future<bool> updateStatusProduk(
      String idKatalogProduk, String statusBaru) async {
    try {
      final cleanId = idKatalogProduk.replaceAll('"', '').trim();

      debugPrint(
          'Supabase UPDATE status → id: $cleanId, status: $statusBaru');

      await _supabase
          .from('katalog_produk')
          .update({'status_produk': statusBaru})
          .eq('id_katalog_produk', cleanId);

      debugPrint('✅ updateStatus berhasil');
      return true;
    } catch (e) {
      debugPrint('ERROR updateStatusProduk: $e');
      return false;
    }
  }
}