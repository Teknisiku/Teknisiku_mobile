import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final supabase = Supabase.instance.client;
  // final String gatewayUrl = "http://10.36.147.133:3000/api/notifikasi";
  // final String gatewayUrl = dotenv.env['GATEWAY_URL'] + ""/api/notifikasi" ?? "";
  final String gatewayUrl = "${dotenv.env['GATEWAY_URL']}/notifikasi";

  Stream<List<Map<String, dynamic>>> getNotificationStream() {
    final userId = AuthService.currentUserProfile?['id_user']?.toString();
    if (userId == null) return const Stream.empty();

    return supabase
        .from('notifikasi')
        .stream(primaryKey: ['id'])
        .eq('id_user', userId)
        .order('created_at', ascending: false);
  }

  Future<List<Map<String, dynamic>>> fetchNotifications() async {
    try {
      final userId = AuthService.currentUserProfile?['id_user']?.toString();
      if (userId == null) return [];

      final response = await supabase
          .from('notifikasi')
          .select()
          .eq('id_user', userId)
          .order('created_at', ascending: false);
      
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print("Error fetching notifications: $e");
      return [];
    }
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
      
      if (response.statusCode != 200) {
        print("Gagal hapus notif: ${response.statusCode} - ${response.body}");
      }
      
      return response.statusCode == 200;
    } catch (e) {
      print("Error deleteNotification: $e");
      return false;
    }
  }

  Future<bool> deleteAllNotifications() async {
    try {
      final token = AuthService.accessToken?.replaceAll('"', '').trim();
      final response = await http.delete(
        Uri.parse("$gatewayUrl/hapus-semua"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      
      if (response.statusCode != 200) {
        print("Gagal hapus semua notif: ${response.statusCode} - ${response.body}");
      }
      
      return response.statusCode == 200;
    } catch (e) {
      print("Error deleteAllNotifications: $e");
      return false;
    }
  }

  Future<bool> sendNotification({
    required String idUser,
    required String title,
    required String body,
    required String type,
    String? relationId,
  }) async {
    try {
      final token = AuthService.accessToken?.replaceAll('"', '').trim();
      final response = await http.post(
        Uri.parse("$gatewayUrl/kirim"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'id_user': idUser,
          'title': title,
          'body': body,
          'type': type,
          'relation_id': relationId,
        }),
      );
      
      if (response.statusCode != 200) {
        print("Gagal kirim notif: ${response.statusCode} - ${response.body}");
      }
      
      return response.statusCode == 200;
    } catch (e) {
      print("Error sendNotification: $e");
      return false;
    }
  }
}