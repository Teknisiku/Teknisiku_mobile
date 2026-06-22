import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:teknisiku/service/auth_service.dart';

class KonsultasiService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  Future<Map<String, dynamic>?> submitKonsultasi({
    required String idPerangkat,
    required String idCabang,
    required String tipeAntrian,
    required String deskripsiKonsultasi,
    List<File>? gambarList,
  }) async {
    final token = AuthService.accessToken;
    if (token == null) return null;

    try {
      final cleanToken = token.replaceAll('"', '').trim();

      // 1. Buat Transaksi (Status 'menunggu', id_teknisi: null)
      final responseTrx = await http.post(
        Uri.parse("$gatewayUrl/transaksi"),
        headers: {
          'Authorization': 'Bearer $cleanToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'id_perangkat': idPerangkat,
          'id_cabang': idCabang,
          'id_teknisi': null, // Menunggu teknisi meng-acc
          'tipe_antrian': tipeAntrian,
          'deskripsi_konsultasi': deskripsiKonsultasi,
          'metode_bayar': 'cash', // Default awal
        }),
      );

      if (responseTrx.statusCode != 201) {
        debugPrint("Gagal membuat transaksi: ${responseTrx.body}");
        return null;
      }

      final trxData = json.decode(responseTrx.body)['data'];
      final String idTransaksi = trxData['id_transaksi'];

      // 2. Jika ada gambar, upload ke gambar-konsultasi/upload
      if (gambarList != null && gambarList.isNotEmpty) {
        final requestUpload = http.MultipartRequest(
          'POST',
          Uri.parse("$gatewayUrl/gambar-konsultasi/upload"),
        );
        requestUpload.headers['Authorization'] = 'Bearer $cleanToken';
        requestUpload.fields['id_transaksi'] = idTransaksi;

        for (var file in gambarList) {
          requestUpload.files.add(
            await http.MultipartFile.fromPath('gambar', file.path),
          );
        }

        final responseUpload = await requestUpload.send();
        final responseData = await http.Response.fromStream(responseUpload);
        
        if (responseUpload.statusCode != 201) {
          debugPrint("❌ Gagal upload gambar konsultasi: ${responseData.body}");
        } else {
          debugPrint("✅ Gambar konsultasi berhasil diunggah: ${responseData.body}");
        }
      }

      return trxData;
    } catch (e) {
      debugPrint("DEBUG ERROR submitKonsultasi: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> getAntrianSettingsByCabang(String idCabang) async {
    final token = AuthService.accessToken;
    if (token == null) return null;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final headers = {'Authorization': 'Bearer $cleanToken'};

      // 1. Ambil detail cabang untuk mendapatkan id_toko
      final resCabang = await http.get(
        Uri.parse("$gatewayUrl/cabang/$idCabang"),
        headers: headers,
      );

      if (resCabang.statusCode != 200) return null;
      final idToko = json.decode(resCabang.body)['id_toko'];

      if (idToko == null) return null;

      // 2. Ambil pengaturan antrian toko
      final resSettings = await http.get(
        Uri.parse("$gatewayUrl/toko/antrian-settings/$idToko"),
        headers: headers,
      );

      if (resSettings.statusCode == 200) {
        return json.decode(resSettings.body);
      }
    } catch (e) {
      debugPrint("Error getAntrianSettingsByCabang: $e");
    }
    return null;
  }
}
