import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:teknisiku/service/auth_service.dart';

class TeknisiTransaksiService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  Future<String?> _getToken() async {
    final token = AuthService.accessToken;
    return token?.replaceAll('"', '').trim();
  }

  Future<Map<String, dynamic>?> getDetailTransaksi(String idTransaksi) async {
    final token = await _getToken();
    if (token == null) return null;

    try {
      final response = await http.get(
        Uri.parse("$gatewayUrl/transaksi-teknisi/$idTransaksi"),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      debugPrint("Error getDetailTransaksi: $e");
    }
    return null;
  }

  Future<bool> ambilPesanan(String idTransaksi, String idTeknisi) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.post(
        Uri.parse("$gatewayUrl/transaksi-teknisi/$idTransaksi/ambil"),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({'id_teknisi': idTeknisi}),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("Error ambilPesanan: $e");
    }
    return false;
  }

  Future<bool> lepasPesanan(String idTransaksi) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.post(
        Uri.parse("$gatewayUrl/transaksi-teknisi/$idTransaksi/lepas"),
        headers: {'Authorization': 'Bearer $token'},
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("Error lepasPesanan: $e");
    }
    return false;
  }

  Future<bool> batalkanPesanan(String idTransaksi) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.post(
        Uri.parse("$gatewayUrl/transaksi-teknisi/$idTransaksi/batalkan"),
        headers: {'Authorization': 'Bearer $token'},
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("Error batalkanPesanan: $e");
    }
    return false;
  }

  Future<bool> lanjutkanStep(String idTransaksi) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.post(
        Uri.parse("$gatewayUrl/transaksi-teknisi/$idTransaksi/lanjutkan"),
        headers: {'Authorization': 'Bearer $token'},
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("Error lanjutkanStep: $e");
    }
    return false;
  }

  Future<bool> simpanPesanan(String idTransaksi, List<Map<String, dynamic>> layanan, List<Map<String, dynamic>> produk) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.post(
        Uri.parse("$gatewayUrl/transaksi-teknisi/$idTransaksi/simpan"),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'layanan_servis': layanan,
          'detail_transaksi': produk,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("Error simpanPesanan: $e");
    }
    return false;
  }

  Future<List<dynamic>> getKatalogJasa() async {
    final token = await _getToken();
    if (token == null) return [];

    try {
      final response = await http.get(
        Uri.parse("$gatewayUrl/katalog-jasa"),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      debugPrint("Error getKatalogJasa: $e");
    }
    return [];
  }

  Future<List<dynamic>> getKatalogProduk() async {
    final token = await _getToken();
    if (token == null) return [];

    try {
      final response = await http.get(
        Uri.parse("$gatewayUrl/katalog-produk"),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      debugPrint("Error getKatalogProduk: $e");
    }
    return [];
  }
}
