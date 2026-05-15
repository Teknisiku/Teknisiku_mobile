import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  // Pattern Singleton supaya instance-nya cuma satu di seluruh aplikasi
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final supabase = Supabase.instance.client;
  final String gatewayUrl = "http://localhost:3000/api";

  // Data ini akan awet selama aplikasi tidak di-restart total
  static Map<String, dynamic>? currentUserProfile;
  static String? _accessToken;

  static String? get accessToken => _accessToken;

  Future<bool> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse("$gatewayUrl/auth/login"),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print("DEBUG DATA DARI BACKEND: $data");

        // Simpan ke static memory
        currentUserProfile = data['user'];
        _accessToken = data['token'] ?? data['access_token'];

        print("Login Berhasil! Token disimpan.");
        return true;
      }
      return false;
    } catch (e) {
      print("Login Error: $e");
      return false;
    }
  }

  Future<Map<String, dynamic>> getUserProfile() async {
    return currentUserProfile ?? {};
  }

  Future<List<dynamic>> getUserDevices() async {
    // Ambil ID dari profile yang sedang login
    final userId = currentUserProfile?['id_user'];

    // Log untuk memastikan apakah userId sudah ada sebelum nembak API
    print("DEBUG: Memulai getUserDevices untuk ID User: $userId");

    if (_accessToken == null) {
      print(
        "DEBUG ERROR: Token tidak ada di memori. User ID saat ini: $userId",
      );
      return [];
    }

    if (userId == null) {
      print(
        "DEBUG ERROR: ID User null. Pastikan login berhasil dan profile tersimpan.",
      );
      return [];
    }

    try {
      final cleanToken = _accessToken!.replaceAll('"', '').trim();
      final fullUrl = "$gatewayUrl/perangkat/my";

      print("DEBUG: Nembak ke URL -> $fullUrl");

      final response = await http.get(
        Uri.parse(fullUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $cleanToken',
        },
      );

      if (response.statusCode == 200) {
        List<dynamic> devices = json.decode(response.body);

        print(
          "DEBUG SUCCESS: Berhasil ambil ${devices.length} perangkat untuk User: $userId",
        );

        return devices.map((device) {
          device['id_owner'] = userId;
          return device;
        }).toList();
      } else {
        // Nampilin error backend lengkap dengan User ID yang bermasalah
        print(
          "DEBUG BACKEND ERROR (Status: ${response.statusCode}): ${response.body}",
        );
        print("Detail: Gagal ambil data perangkat untuk User ID: $userId");
        return [];
      }
    } catch (e) {
      // Nampilin error koneksi/sistem dengan User ID-nya
      print(
        "DEBUG EXCEPTION: Terjadi error saat fetching perangkat untuk ID: $userId. Error: $e",
      );
      return [];
    }
  }

  Future<void> logout() async {
    await supabase.auth.signOut();
    currentUserProfile = null;
    _accessToken = null;
  }
}
