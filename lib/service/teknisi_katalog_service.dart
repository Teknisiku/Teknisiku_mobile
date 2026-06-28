import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:teknisiku/service/auth_service.dart';

class TeknisiKatalogService {
  final String _baseUrl = dotenv.env['GATEWAY_URL'] ?? '';
  final _supabase = Supabase.instance.client;

  String get _baseUrlClean {
    String base = _baseUrl;
    if (base.endsWith('/')) base = base.substring(0, base.length - 1);
    // Hapus '/api' jika ada di akhir untuk menghindari double '/api'
    if (base.endsWith('/api')) {
      base = base.substring(0, base.length - 4);
    }
    return base;
  }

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

  // ── Ambil produk by cabang ─────────────────────────────────────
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
  Future<List<String>> getGambarProdukByNama(String namaProduk) async {
    try {
      if (namaProduk.trim().isEmpty) return [];

      final Set<String> gambarSet = {};

      final List<dynamic> produkList = await _supabase
          .from('katalog_produk')
          .select('id_katalog_produk, gambar')
          .ilike('nama_produk', namaProduk.trim());

      debugPrint(
        '🔍 getGambarProdukByNama: ${produkList.length} produk ditemukan untuk "$namaProduk"',
      );

      for (final p in produkList) {
        final gambarUtama = p['gambar']?.toString().trim() ?? '';
        if (gambarUtama.isNotEmpty) gambarSet.add(gambarUtama);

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
  Future<List<String>> getGambarProdukByIdList(
      String idKatalogProduk, String idCabang) async {
    try {
      final List<dynamic> semuaProdukCabang = await _supabase
          .from('katalog_produk')
          .select('id_katalog_produk')
          .eq('id_cabang', idCabang);

      debugPrint('🔍 getGambarProdukByIdList: ${semuaProdukCabang.length} produk di cabang $idCabang');

      final Set<String> gambarSet = {};

      for (final p in semuaProdukCabang) {
        final id = p['id_katalog_produk']?.toString().trim() ?? '';
        if (id.isEmpty || id != idKatalogProduk) continue;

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

  // ── Update stok ──────────────────────────────────────────────────
  Future<bool> updateStokProduk({
    required String idKatalogProduk,
    required int stokBaru,
  }) async {
    try {
      final cleanId = idKatalogProduk.replaceAll('"', '').trim();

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

  Future<bool> updateStok(String idKatalogProduk, int stokBaru) async {
    return updateStokProduk(
      idKatalogProduk: idKatalogProduk,
      stokBaru: stokBaru,
    );
  }

  // ── Update status aktif/nonaktif ───────────────────────────────
  Future<bool> updateStatusProduk(
    String idKatalogProduk,
    String statusBaru,
  ) async {
    try {
      final cleanId = idKatalogProduk.replaceAll('"', '').trim();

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

  // ═══════════════════════════════════════════════════════════════════
  // GET TRANSAKSI DENGAN ULASAN - VIA API GATEWAY
  // SAMA SEPERTI DI JASA PAGE DETAIL
  // ═══════════════════════════════════════════════════════════════════
  Future<List<Map<String, dynamic>>> getTransaksiProduk(String idKatalogProduk) async {
    debugPrint('🚀🚀🚀 getTransaksiProduk DIPANGGIL dengan id: $idKatalogProduk');
    
    try {
      final cleanId = idKatalogProduk.replaceAll('"', '').trim();

      // 1. Ambil detail produk (nama_produk dan id_cabang)
      final produkResponse = await _supabase
          .from('katalog_produk')
          .select('nama_produk, id_cabang')
          .eq('id_katalog_produk', cleanId)
          .maybeSingle();

      if (produkResponse == null) {
        debugPrint('⚠️ Produk tidak ditemukan');
        return [];
      }

      final String namaProduk = produkResponse['nama_produk']?.toString() ?? 'Produk';
      final String idCabang = produkResponse['id_cabang']?.toString() ?? '';

      debugPrint('🔍 Nama produk: $namaProduk, ID Cabang: $idCabang');

      // 2. Ambil token
      final token = await _getToken();
      if (token == null) {
        debugPrint('❌ Token tidak ditemukan');
        return [];
      }

      // 3. Panggil API Gateway untuk mendapatkan data cabang detail
      // Karena GATEWAY_URL = http://10.251.153.223:3000/api
      // Maka _baseUrlClean = http://10.251.153.223:3000
      final url = '$_baseUrlClean/api/cabang/$idCabang';
      debugPrint('🔍 Fetching cabang detail from: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: _headersJson(token),
      );

      if (response.statusCode != 200) {
        debugPrint('❌ API Error: ${response.statusCode} - ${response.body}');
        return [];
      }

      final Map<String, dynamic> cabangData = json.decode(response.body);
      final List<dynamic> reviews = cabangData['reviews'] ?? [];

      debugPrint('🔍 Total reviews dari cabang: ${reviews.length}');

      // 4. Filter reviews yang terkait dengan produk ini
      final filteredReviews = reviews.where((r) {
        final review = r as Map<String, dynamic>;
        final layanan = review['layanan'] ?? review['nama_produk'] ?? review['produk'] ?? '';
        
        if (layanan is List) {
          return layanan.any((l) => 
            l.toString().trim().toLowerCase() == namaProduk.trim().toLowerCase()
          );
        } else if (layanan is String) {
          return layanan.trim().toLowerCase() == namaProduk.trim().toLowerCase();
        }
        return false;
      }).toList();

      debugPrint('🔍 Reviews yang sesuai dengan produk: ${filteredReviews.length}');

      if (filteredReviews.isEmpty) {
        debugPrint('⚠️ Tidak ada review untuk produk ini');
        return [];
      }

      // 5. Format data seperti yang diharapkan DetailProdukTeknisiPage
      final List<Map<String, dynamic>> result = [];
      for (final item in filteredReviews) {
        final review = item as Map<String, dynamic>;
        final Map<String, dynamic> data = {
          'id_transaksi': review['id_transaksi'] ?? '',
          'id_user': review['id_user'] ?? '',
          'skor_review': review['skor_review'] ?? 0,
          'komentar_review': review['komentar_review'] ?? review['comment'] ?? '',
          'gambar_review': review['gambar_review'] ?? '',
          'tanggal_order': review['tanggal'] ?? review['created_at'] ?? '',
          'created_at': review['created_at'] ?? '',
          'deskripsi_konsultasi': review['deskripsi_konsultasi'] ?? '',
          'nama_produk': namaProduk,
          'pengguna': {
            'id_user': review['id_user'] ?? '',
            'nama': review['user'] ?? 'Pengguna',
            'gambar_profile': review['gambar_profile'] ?? '',
          },
          'jumlah': review['jumlah'] ?? 1,
          'harga_produk': review['harga_produk'] ?? 0,
        };
        result.add(data);
        
        final komentar = data['komentar_review']?.toString() ?? '';
        final preview = komentar.length > 30 ? '${komentar.substring(0, 30)}...' : komentar;
        debugPrint('📝 Review: skor=${data['skor_review']}, komentar=$preview');
      }

      debugPrint('✅ getTransaksiProduk: ${result.length} ulasan ditemukan');
      return result;
    } catch (e) {
      debugPrint('❌❌❌ ERROR getTransaksiProduk: $e');
      debugPrint('❌❌❌ Stacktrace: ${StackTrace.current}');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getTransaksiByProduk(String idKatalogProduk) async {
    try {
      final cleanId = idKatalogProduk.replaceAll('"', '').trim();

      final List<dynamic> response = await _supabase
          .from('detail_transaksi')
          .select('''
            id_detail_transaksi,
            harga_produk,
            jumlah,
            created_at,
            transaksi:id_transaksi (
              tanggal_order,
              status_servis,
              total_bayar,
              skor_review,
              komentar_review,
              gambar_review
            )
          ''')
          .eq('id_katalog_produk', cleanId)
          .order('created_at', ascending: false);

      return response.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (e) {
      debugPrint('ERROR getTransaksiByProduk: $e');
      return [];
    }
  }
}