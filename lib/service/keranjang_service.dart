import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class KeranjangService {
  static final KeranjangService _instance = KeranjangService._internal();
  factory KeranjangService() => _instance;
  KeranjangService._internal();

  // final String gatewayUrl = "http://192.168.1.6:3000/api";
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";


  Map<String, String>? _authHeaders() {
    final String? token = AuthService.accessToken;
    if (token == null) return null;
    final cleanToken = token.replaceAll('"', '').trim();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $cleanToken',
    };
  }

  /// Ambil detail produk berdasarkan ID
  Future<Map<String, dynamic>?> getKatalogProduk(String idKatalogProduk) async {
    try {
      final headers = _authHeaders();
      if (headers == null) return null;

      final response = await http.get(
        Uri.parse("$gatewayUrl/katalog-produk/$idKatalogProduk"),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      print("DEBUG ERROR katalog-produk: ${response.statusCode}");
      return null;
    } catch (e) {
      print("DEBUG EXCEPTION getKatalogProduk: $e");
      return null;
    }
  }

  /// Ambil detail toko berdasarkan ID
  Future<Map<String, dynamic>?> getToko(String idToko) async {
    try {
      final headers = _authHeaders();
      if (headers == null) return null;

      final response = await http.get(
        Uri.parse("$gatewayUrl/toko/$idToko"),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      print("DEBUG ERROR toko: ${response.statusCode}");
      return null;
    } catch (e) {
      print("DEBUG EXCEPTION getToko: $e");
      return null;
    }
  }

  /// Buat transaksi baru — dipanggil saat tombol "Beli Produk" diklik
  Future<Map<String, dynamic>?> buatTransaksi({
    required String idPerangkat,
    required String idCabang,
    required String idTeknisi,
    required String tipeAntrian,
    required String metodeBayar,
    required double totalBayar,
  }) async {
    try {
      final headers = _authHeaders();
      if (headers == null) return null;

      final body = json.encode({
        "id_perangkat": idPerangkat,
        "id_cabang": idCabang,
        "id_teknisi": idTeknisi,
        "tipe_antrian": tipeAntrian,
        "metode_bayar": metodeBayar,
        "total_bayar": totalBayar,
      });

      final response = await http.post(
        Uri.parse("$gatewayUrl/transaksi"),
        headers: headers,
        body: body,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print("DEBUG SUCCESS: Transaksi berhasil dibuat.");
        return json.decode(response.body);
      }
      print("DEBUG ERROR transaksi: ${response.statusCode} - ${response.body}");
      return null;
    } catch (e) {
      print("DEBUG EXCEPTION buatTransaksi: $e");
      return null;
    }
  }
}