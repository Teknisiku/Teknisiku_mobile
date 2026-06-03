import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class PerangkatService {
  final supabase = Supabase.instance.client;
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  /// Fungsi untuk menambah perangkat via API Gateway (Multipart)
  Future<bool> addDevice({
    required String nama,
    required String merk,
    required String model,
    String? deskripsi,
    String? serialNumber,
    Uint8List? imageBytes,
    String? ext,
  }) async {
    final token = AuthService.accessToken;
    if (token == null) return false;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      var request = http.MultipartRequest('POST', Uri.parse("$gatewayUrl/perangkat"));
      
      // Header
      request.headers['Authorization'] = 'Bearer $cleanToken';

      // Field Teks
      request.fields['nama'] = nama;
      request.fields['merk'] = merk;
      request.fields['model'] = model;
      request.fields['deskripsi'] = deskripsi ?? '';
      request.fields['serial_number'] = serialNumber ?? '';

      // Field Gambar (jika ada)
      if (imageBytes != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'foto_perangkat', // Nama field harus sesuai dengan multer di Express
          imageBytes,
          filename: 'device_upload.${ext ?? 'jpg'}',
        ));
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 201 || response.statusCode == 200) {
        debugPrint("DEBUG: Berhasil tambah via Gateway.");
        return true;
      } else {
        debugPrint("DEBUG: Gagal Gateway (${response.statusCode}): ${response.body}");
        return false;
      }
    } catch (e) {
      debugPrint("DEBUG ERROR addDevice: $e");
      return false;
    }
  }

  /// Fungsi untuk memperbarui perangkat via API Gateway (Multipart)
  Future<bool> updateDevice({
    required String idPerangkat,
    required String nama,
    required String merk,
    required String model,
    String? deskripsi,
    String? serialNumber,
    Uint8List? imageBytes,
    String? ext,
    bool deleteExistingImage = false,
  }) async {
    final token = AuthService.accessToken;
    if (token == null) return false;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      var request = http.MultipartRequest('POST', Uri.parse("$gatewayUrl/perangkat/$idPerangkat"));
      
      request.headers['Authorization'] = 'Bearer $cleanToken';

      // PENTING: Masukkan flag hapus di paling atas agar multer pasti membacanya
      if (deleteExistingImage) {
        request.fields['status_foto'] = 'hapus';
      }

      request.fields['nama'] = nama;
      request.fields['merk'] = merk;
      request.fields['model'] = model;
      request.fields['deskripsi'] = deskripsi ?? '';
      request.fields['serial_number'] = serialNumber ?? '';

      if (imageBytes != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'foto_perangkat',
          imageBytes,
          filename: 'device_update.${ext ?? 'jpg'}',
        ));
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      return response.statusCode == 200;
    } catch (e) {
      debugPrint("DEBUG ERROR updateDevice: $e");
      return false;
    }
  }

  /// Fungsi untuk menghapus perangkat
  Future<bool> deleteDevice(String idPerangkat) async {
    final token = AuthService.accessToken;
    if (token == null) return false;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.delete(
        Uri.parse("$gatewayUrl/perangkat/$idPerangkat"),
        headers: {
          'Authorization': 'Bearer $cleanToken',
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("DEBUG ERROR deleteDevice: $e");
      return false;
    }
  }
}
