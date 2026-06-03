import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final supabase = Supabase.instance.client;
  // final String gatewayUrl = "http://10.36.147.133:3000/api/notifikasi";
  // final String gatewayUrl = dotenv.env['GATEWAY_URL'] + ""/api/notifikasi" ?? "";
  final String gatewayUrl = "${dotenv.env['GATEWAY_URL']}/api/notifikasi";

  Stream<List<Map<String, dynamic>>> getNotificationStream() {
    final userId = AuthService.currentUserProfile?['id_user']?.toString();
    if (userId == null) return const Stream.empty();

    // Pastikan tabel sudah di-enable realtime di Supabase Dashboard
    return supabase
        .from('notifikasi')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false);
        
  }

  Future<bool> markAsRead(String notifId) async {
    try {
      final token = AuthService.accessToken?.replaceAll('"', '').trim();
      final response = await http.put(
        Uri.parse("$gatewayUrl/baca/$notifId"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteNotification(String notifId) async {
    try {
      final token = AuthService.accessToken?.replaceAll('"', '').trim();
      final response = await http.delete(
        Uri.parse("$gatewayUrl/hapus/$notifId"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}