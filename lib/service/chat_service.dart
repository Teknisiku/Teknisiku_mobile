import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ChatService {
  // Pattern Singleton supaya instance-nya cuma satu di seluruh aplikasi
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;
  ChatService._internal();

  final supabase = Supabase.instance.client;
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  // =========================================================================
  // FUNGSI UTAMA: MENGAMBIL DATA CHAT (SEMENTARA MENGGUNAKAN DATA DUMMY)
  // =========================================================================
  Future<List<Map<String, dynamic>>> getDummyChats() async {
    // 1. Mengambil data token dan profil dari AuthService (jika nanti dibutuhkan untuk API)
    final token = AuthService.accessToken;
    final userProfile = await AuthService().getUserProfile();
    final userId = userProfile?['id_user'];

    debugPrint("DEBUG CHAT SERVICE: Mengambil chat untuk user ID: $userId");

    // 2. Simulasi delay network loading selama 1 detik
    await Future.delayed(const Duration(seconds: 1));

    // 3. Mengembalikan struktur data dummy yang siap pakai
    return [
      {
        "store_name": "Pandu Tukang Sihir",
        "store_location": "Golden Service Tembalang",
        "last_message": "Sudah selesai kak laptopnya gampang banget, adek saya aja bisa :)",
        "unread_count": 3,
        "time": "11:45 AM",
        "store_avatar": "https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150",
      },
      {
        "store_name": "Mahateknisi Ifad Polirevo",
        "store_location": "Apple Service Banyumanik",
        "last_message": "Anda: Selamat siang, saya ingin nambah SSD-nya bisa nggak?",
        "unread_count": 0,
        "time": "Kemarin\n11:25 AM",
        "store_avatar": "", 
      },
      {
        "store_name": "Cantika Komputer",
        "store_location": "PCC Service Center",
        "last_message": "Ditunggu kedatangannya di toko ya kak.",
        "unread_count": 0,
        "time": "23 Mei",
        "store_avatar": "https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150",
      },
    ];
  }

  // =========================================================================
  // PLACEHOLDER: JIKA NANTI BACKEND GATEWAY SUDAH SIAP (Tinggal dipakai)
  // =========================================================================
  Future<List<dynamic>> getRemoteChats() async {
    final token = AuthService.accessToken;
    if (token == null) return [];

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/chat/my"), // Sesuaikan endpoint endpoint API-mu nanti
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $cleanToken',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return [];
    } catch (e) {
      debugPrint("Chat Service Error: $e");
      return [];
    }
  }
}