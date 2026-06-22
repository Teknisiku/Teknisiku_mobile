import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:teknisiku/service/auth_service.dart';

class TeknisiKatalogService {
  final String _baseUrl = dotenv.env['GATEWAY_URL'] ?? '';
  final _supabase = Supabase.instance.client;

  String get _baseUrlClean => _baseUrl.endsWith('/')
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
      String? idUser = AuthService.currentUserProfile?['id_user']?.toString();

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

  // ── Ambil produk by cabang — langsung Supabase (bypass gateway) ──
  Future<List<Map<String, dynamic>>> getProdukByCabang(String idCabang) async {
    try {
      final String cleanTarget = idCabang.replaceAll('"', '').trim();

      if (cleanTarget.isEmpty || cleanTarget == 'null') return [];

      debugPrint('Supabase SELECT produk → id_cabang: $cleanTarget');

      final List<dynamic> response = await _supabase
          .from('katalog_produk')
          .select('*')
          .eq('id_cabang', cleanTarget)
          .order('created_at', ascending: true);

      final result = response
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      debugPrint('✅ getProdukByCabang: ${result.length} produk ditemukan');
      return result;
    } catch (e) {
      debugPrint('ERROR getProdukByCabang: $e');
      return [];
    }
  }

  // ── Ambil gambar dari katalog_produk_gambar by id ────────────
  Future<List<String>> getGambarProduk(String idKatalogProduk) async {
    try {
      final cleanId = idKatalogProduk.replaceAll('"', '').trim();

      final List<dynamic> response = await _supabase
          .from('katalog_produk_gambar')
          .select('url_gambar')
          .eq('id_katalog_produk', cleanId)
          .order('created_at', ascending: true);

      return response
          .map(
            (e) => (e as Map<String, dynamic>)['url_gambar']?.toString() ?? '',
          )
          .where((url) => url.isNotEmpty)
          .toList();
    } catch (e) {
      debugPrint('ERROR getGambarProduk: $e');
      return [];
    }
  }

  // ── Ambil gambar lintas cabang berdasarkan nama produk ────────
  // Dipakai di teknisi karena gambar bisa tersimpan dengan
  // id_katalog_produk milik cabang lain (misal cabang owner).
  Future<List<String>> getGambarProdukByNama(String namaProduk) async {
    try {
      if (namaProduk.trim().isEmpty) return [];

      final Set<String> gambarSet = {};

      // ── Langkah 1: ambil gambar dari kolom 'gambar' di katalog_produk
      // untuk semua cabang yang punya nama produk sama.
      // Ini sebagai fallback utama karena RLS mungkin memblokir
      // akses ke tabel katalog_produk_gambar untuk role teknisi.
      final List<dynamic> produkList = await _supabase
          .from('katalog_produk')
          .select('id_katalog_produk, gambar')
          .ilike('nama_produk', namaProduk.trim());
      // pakai ilike agar tidak sensitif terhadap trailing space

      debugPrint(
        '🔍 getGambarProdukByNama: ${produkList.length} produk ditemukan untuk "$namaProduk"',
      );

      for (final p in produkList) {
        // Gambar utama dari kolom 'gambar'
        final gambarUtama = p['gambar']?.toString().trim() ?? '';
        if (gambarUtama.isNotEmpty) gambarSet.add(gambarUtama);

        // ── Langkah 2: coba ambil dari tabel relasi katalog_produk_gambar
        final id = p['id_katalog_produk']?.toString().trim() ?? '';
        if (id.isNotEmpty) {
          debugPrint('🔍 Fetching katalog_produk_gambar untuk id: "$id"');
          try {
            final List<dynamic> gambarRelasi = await _supabase
                .from('katalog_produk_gambar')
                .select('url_gambar')
                .eq('id_katalog_produk', id)
                .order('created_at', ascending: true);

            debugPrint(
              '🔍 Hasil katalog_produk_gambar untuk $id: ${gambarRelasi.length} baris',
            );

            for (final g in gambarRelasi) {
              final url =
                  (g as Map<String, dynamic>)['url_gambar']
                      ?.toString()
                      .trim() ??
                  '';
              if (url.isNotEmpty) gambarSet.add(url);
            }
          } catch (e) {
            // RLS memblokir — tidak apa-apa, tetap lanjut dengan gambar utama
            debugPrint(
              '⚠️ katalog_produk_gambar diblokir RLS untuk id $id: $e',
            );
          }
        }
      }

      debugPrint(
        '✅ getGambarProdukByNama "$namaProduk": ${gambarSet.length} gambar total',
      );
      return gambarSet.toList();
    } catch (e) {
      debugPrint('ERROR getGambarProdukByNama: $e');
      return [];
    }
  }

  // Fetch gambar dari semua cabang satu toko berdasarkan id_cabang teknisi
  // Menggunakan join ke tabel cabang untuk dapat id_toko, 
  // lalu ambil semua id_katalog_produk satu toko
  Future<List<String>> getGambarProdukByIdList(
      String idKatalogProduk, String idCabang) async {
    try {
      // Ambil semua produk dari cabang teknisi ini dulu
      // lalu cari gambar berdasarkan id yang sama persis
      // (tidak pakai nama agar tidak kena masalah RLS/ilike)
      final List<dynamic> semuaProdukCabang = await _supabase
          .from('katalog_produk')
          .select('id_katalog_produk')
          .eq('id_cabang', idCabang);

      debugPrint('🔍 getGambarProdukByIdList: ${semuaProdukCabang.length} produk di cabang $idCabang');

      final Set<String> gambarSet = {};

      for (final p in semuaProdukCabang) {
        final id = p['id_katalog_produk']?.toString().trim() ?? '';
        if (id.isEmpty || id != idKatalogProduk) continue;

        // Hanya fetch untuk id yang matching
        final List<dynamic> gambar = await _supabase
            .from('katalog_produk_gambar')
            .select('url_gambar')
            .eq('id_katalog_produk', id);

        debugPrint('🔍 gambar untuk id $id: ${gambar.length} hasil');

        for (final g in gambar) {
          final url = (g as Map<String, dynamic>)['url_gambar']
                  ?.toString()
                  .trim() ??
              '';
          if (url.isNotEmpty) gambarSet.add(url);
        }
      }

      return gambarSet.toList();
    } catch (e) {
      debugPrint('ERROR getGambarProdukByIdList: $e');
      return [];
    }
  }

  // ── Update stok — langsung ke Supabase (bypass gateway) ──────
  Future<bool> updateStokProduk({
    required String idKatalogProduk,
    required int stokBaru,
  }) async {
    try {
      final cleanId = idKatalogProduk.replaceAll('"', '').trim();

      final session = _supabase.auth.currentSession;
      debugPrint('🔑 Session user: ${session?.user.id}');
      debugPrint('🔑 Token ada: ${session?.accessToken != null}');
      if (session?.accessToken != null) {
        debugPrint(
          '🔑 Token (50 char): ${session!.accessToken.substring(0, 50)}',
        );
      }

      debugPrint('Supabase UPDATE stok → id: $cleanId, stok: $stokBaru');

      final result = await _supabase
          .from('katalog_produk')
          .update({'stok': stokBaru})
          .eq('id_katalog_produk', cleanId)
          .select();

      debugPrint('✅ updateStok result: $result');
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
  Future<bool> updateStatusProduk(
    String idKatalogProduk,
    String statusBaru,
  ) async {
    try {
      final cleanId = idKatalogProduk.replaceAll('"', '').trim();

      final session = _supabase.auth.currentSession;
      debugPrint('🔑 Session user (status): ${session?.user.id}');
      debugPrint('🔑 Token ada (status): ${session?.accessToken != null}');

      debugPrint('Supabase UPDATE status → id: $cleanId, status: $statusBaru');

      final result = await _supabase
          .from('katalog_produk')
          .update({'status_produk': statusBaru})
          .eq('id_katalog_produk', cleanId)
          .select();

      debugPrint('✅ updateStatus result: $result');
      return true;
    } catch (e) {
      debugPrint('ERROR updateStatusProduk: $e');
      return false;
    }
  }
}