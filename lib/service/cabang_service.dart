import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:teknisiku/service/auth_service.dart';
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
}
