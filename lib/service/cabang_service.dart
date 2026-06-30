import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/cabangdetail_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class CabangService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  /// Mengambil detail cabang berdasarkan ID
  Future<Map<String, dynamic>?> getCabangDetail(String idCabang) async {
    final token = AuthService.accessToken;
    if (token == null) return null;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/cabang/$idCabang"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      debugPrint("DEBUG ERROR getCabangDetail: $e");
    }
    return null;
  }

  /// Mengambil daftar jasa (katalog_jasa) berdasarkan ID Cabang
  Future<List<dynamic>> getKatalogJasa(String idCabang) async {
    final token = AuthService.accessToken;
    if (token == null) return [];

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/katalog-jasa"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> allJasa = json.decode(response.body);
        return allJasa
            .where((jasa) => jasa['id_cabang'].toString() == idCabang)
            .toList();
      }
    } catch (e) {
      debugPrint("DEBUG ERROR getKatalogJasa: $e");
    }
    return [];
  }

  /// Mengambil daftar produk (katalog_produk) berdasarkan ID Cabang
  Future<List<dynamic>> getKatalogProduk(String idCabang) async {
    final token = AuthService.accessToken;
    if (token == null) return [];

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/katalog-produk"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> allProduk = json.decode(response.body);
        return allProduk
            .where((produk) => produk['id_cabang'].toString() == idCabang)
            .toList();
      }
    } catch (e) {
      debugPrint("DEBUG ERROR getKatalogProduk: $e");
    }
    return [];
  }

  /// Mengambil status buka/tutup untuk cabang tertentu
  Future<Map<String, dynamic>?> getBranchStatus(String idCabang) async {
    final token = AuthService.accessToken;
    if (token == null) return null;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/jam_operasional/status?id_cabang=$idCabang"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        if (data.isNotEmpty) return data.first;
      }
    } catch (e) {
      debugPrint("DEBUG ERROR getBranchStatus: $e");
    }
    return null;
  }

  /// Mengambil jam operasional (7 hari) berdasarkan ID Toko
  Future<List<dynamic>> getJamOperasionalByToko(String idToko) async {
    final token = AuthService.accessToken;
    if (token == null) return [];
    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/jam_operasional/toko/$idToko"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      debugPrint("DEBUG ERROR getJamOperasionalByToko: $e");
    }
    return [];
  }

  /// Mengambil detail produk berdasarkan ID katalog produk
  Future<Map<String, dynamic>?> getKatalogProdukDetail(String idProduk) async {
    final token = AuthService.accessToken;
    if (token == null) return null;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/katalog-produk"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> allProduk = json.decode(response.body);
        final produk = allProduk.where((produk) {
          return produk['id_katalog_produk'].toString() == idProduk;
        }).toList();

        if (produk.isNotEmpty) {
          return Map<String, dynamic>.from(produk.first);
        }
      }
    } catch (e) {
      debugPrint("DEBUG ERROR getKatalogProdukDetail: $e");
    }
    return null;
  }

  /// Mengambil katalog jasa dengan rating & review real dari transaksi melalui relasi layanan_servis
  Future<List<Map<String, dynamic>>> getKatalogJasaWithReviews(String idCabang) async {
    final jasaList = await getKatalogJasa(idCabang);
    if (jasaList.isEmpty) return [];

    final detailService = CabangDetailService();
    final detail = await detailService.getDetailCabang(idCabang);

    final Map<String, List<int>> reviewMap = {};
    final reviews = detail?['reviews'] as List<dynamic>? ?? [];
    for (var review in reviews) {
      if (review is Map) {
        final skor = review['skor_review'];
        final layananList = review['layanan'] as List<dynamic>? ?? [];
        for (var layanan in layananList) {
          final nama = layanan.toString();
          reviewMap.putIfAbsent(nama, () => []);
          if (skor != null) {
            reviewMap[nama]!.add(int.tryParse(skor.toString()) ?? 0);
          }
        }
      }
    }

    return jasaList.map((jasa) {
      final jasaMap = Map<String, dynamic>.from(jasa is Map ? jasa : {});
      final namaLayanan = (jasaMap['nama_layanan'] ?? '').toString();
      final ratings = reviewMap[namaLayanan] ?? [];
      final totalRating = ratings.isEmpty ? 0 : ratings.reduce((a, b) => a + b);
      final avgRating = ratings.isEmpty ? null : (totalRating / ratings.length);
      jasaMap['rating'] = avgRating?.toStringAsFixed(1);
      jasaMap['review_count'] = ratings.length;
      return jasaMap;
    }).toList();
  }

  /// Mengambil katalog produk dengan rating & review real dari transaksi melalui relasi detail_transaksi
  Future<List<Map<String, dynamic>>> getKatalogProdukWithReviews(String idCabang) async {
    final produkList = await getKatalogProduk(idCabang);
    if (produkList.isEmpty) return [];

    final detailService = CabangDetailService();
    final detail = await detailService.getDetailCabang(idCabang);

    final Map<String, List<int>> reviewMap = {};
    final reviews = detail?['reviews'] as List<dynamic>? ?? [];
    for (var review in reviews) {
      if (review is Map) {
        final skor = review['skor_review'];
        final produkArr = review['produk'] as List<dynamic>? ?? [];
        for (var prod in produkArr) {
          final nama = prod.toString();
          reviewMap.putIfAbsent(nama, () => []);
          if (skor != null) {
            reviewMap[nama]!.add(int.tryParse(skor.toString()) ?? 0);
          }
        }
      }
    }

    return produkList.map((p) {
      final produkMap = Map<String, dynamic>.from(p is Map ? p : {});
      final namaProduk = (produkMap['nama_produk'] ?? '').toString();
      final ratings = reviewMap[namaProduk] ?? [];
      final totalRating = ratings.isEmpty ? 0 : ratings.reduce((a, b) => a + b);
      final avgRating = ratings.isEmpty ? null : (totalRating / ratings.length);
      produkMap['rating'] = avgRating?.toStringAsFixed(1);
      produkMap['review_count'] = ratings.length;
      return produkMap;
    }).toList();
  }
}
