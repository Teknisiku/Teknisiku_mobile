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

  Future<Map<String, dynamic>?> createMidtransTransaction({
    required String idTransaksi,
    required double amount,
    required Map<String, dynamic> customerDetails,
    required List<Map<String, dynamic>> itemDetails,
  }) async {
    final token = await _getToken();
    if (token == null) return null;

    try {
      final response = await http.post(
        Uri.parse("$gatewayUrl/pembayaran/create-transaction"),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'id_transaksi': idTransaksi,
          'amount': amount,
          'customer_details': customerDetails,
          'item_details': itemDetails,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      debugPrint("Error createMidtransTransaction: $e");
    }
    return null;
  }

  Future<List<dynamic>> getPaymentMethods(String idToko) async {
    final token = await _getToken();
    if (token == null) return [];

    try {
      final response = await http.get(
        Uri.parse("$gatewayUrl/pembayaran/methods?id_toko=$idToko"),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      debugPrint("Error getPaymentMethods: $e");
    }
    return [];
  }

  Future<bool> togglePaymentMethod({
    required String idToko,
    required String jenisPembayaran,
    required String namaPenyedia,
    required bool isAktif,
    String? nomorRekening,
    String? qrUrl,
    String? kodeMerchant,
  }) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.post(
        Uri.parse("$gatewayUrl/pembayaran/toggle"),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'id_toko': idToko,
          'jenis_pembayaran': jenisPembayaran,
          'nama_penyedia': namaPenyedia,
          'is_aktif': isAktif,
          'nomor_rekening_va': nomorRekening,
          'qr_url': qrUrl,
          'kode_merchant': kodeMerchant,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("Error togglePaymentMethod: $e");
    }
    return false;
  }

  // CATATAN: Sebelumnya di sini ada method getProfilTeknisiByEmail() untuk
  // mencari id_cabang lewat lookup GET /teknisi/teknisi + cocokkan email.
  // Method itu dihapus karena ternyata AuthService.currentUserProfile
  // sudah langsung membawa id_cabang & id_teknisi sejak proses login
  // (lihat TeknisiPilihItemPage._fetchKatalog), jadi lookup tambahan ini
  // tidak diperlukan lagi.


  /// FIX: tambah parameter idCabang agar hanya katalog jasa milik
  /// cabang teknisi yang login yang diambil, bukan get all.
  Future<List<dynamic>> getKatalogJasa({String? idCabang}) async {
    final token = await _getToken();
    if (token == null) return [];

    try {
      final queryParams = <String, String>{};
      if (idCabang != null && idCabang.isNotEmpty) {
        queryParams['id_cabang'] = idCabang;
      }

      final uri = Uri.parse("$gatewayUrl/katalog-jasa").replace(
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );

      final response = await http.get(
        uri,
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

  /// FIX: tambah parameter idCabang dan statusProduk.
  /// Default statusProduk = 'aktif' supaya teknisi hanya melihat
  /// produk yang memang boleh dipilih untuk transaksi.
  Future<List<dynamic>> getKatalogProduk({
    String? idCabang,
    String? statusProduk = 'aktif',
  }) async {
    final token = await _getToken();
    if (token == null) return [];

    try {
      final queryParams = <String, String>{};
      if (idCabang != null && idCabang.isNotEmpty) {
        queryParams['id_cabang'] = idCabang;
      }
      if (statusProduk != null && statusProduk.isNotEmpty) {
        queryParams['status_produk'] = statusProduk;
      }

      final uri = Uri.parse("$gatewayUrl/katalog-produk").replace(
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );

      final response = await http.get(
        uri,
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