import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  // Pattern Singleton supaya instance-nya cuma satu di seluruh aplikasi
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final supabase = Supabase.instance.client;
  final String gatewayUrl = "http://192.168.18.175:3000/api";

  // Data ini akan awet selama aplikasi tidak di-restart total
  static Map<String, dynamic>? currentUserProfile;
  static String? _accessToken;

  static String? get accessToken => _accessToken;

  // Fungsi untuk memuat data dari cache saat aplikasi pertama kali dibuka
  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final String? userJson = prefs.getString('user_profile');
    final String? token = prefs.getString('access_token');

    if (userJson != null && token != null) {
      currentUserProfile = json.decode(userJson);
      _accessToken = token;
      debugPrint("DEBUG: Sesi lama ditemukan untuk: ${currentUserProfile?['nama']}");
    }
  }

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

        // SIMPAN KE CACHE (SharedPreferences)
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_profile', json.encode(currentUserProfile));
        await prefs.setString('access_token', _accessToken!);

        print("Login Berhasil! Sesi disimpan ke cache.");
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
    final userId = currentUserProfile?['id_user'];
    if (_accessToken == null || userId == null) return [];

    try {
      final cleanToken = _accessToken!.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/perangkat/my"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $cleanToken',
        },
      );

      if (response.statusCode == 200) {
        List<dynamic> devices = json.decode(response.body);
        return devices.map((device) {
          device['id_owner'] = userId;
          return device;
        }).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<void> logout() async {
    try {
      // 1. Hapus dari cache
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('user_profile');
      await prefs.remove('access_token');

      // 2. Sign out dari Supabase
      await Supabase.instance.client.auth.signOut();
      
      // 3. Bersihkan memori
      _accessToken = null;
      currentUserProfile = null;
      
      debugPrint("DEBUG: Logout berhasil, cache dibersihkan.");
    } catch (e) {
      debugPrint("Logout Error: $e");
    }
  }
}
