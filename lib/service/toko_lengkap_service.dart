import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class TokoLengkapService {
  static final TokoLengkapService _instance = TokoLengkapService._internal();
  factory TokoLengkapService() => _instance;
  TokoLengkapService._internal();

  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  static const List<String> filterOptions = [
    'Populer',
    'Terbaik',
    'Terlengkap',
  ];

  Future<List<Map<String, dynamic>>> getPlatforms() async {
    try {
      final response = await http.get(
        Uri.parse("$gatewayUrl/platform-kategori"),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      debugPrint("ERROR getPlatforms: $e");
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getTokoList() async {
    try {
      final response = await http.get(
        Uri.parse("$gatewayUrl/toko/list"),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      debugPrint("ERROR getTokoList: $e");
      return [];
    }
  }

  Future<Map<String, dynamic>?> getTokoByUserId(String userId) async {
    try {
      final response = await http.get(
        Uri.parse("$gatewayUrl/toko/user/$userId"),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data is Map<String, dynamic> ? data : null;
      }
      return null;
    } catch (e) {
      debugPrint("ERROR getTokoByUserId: $e");
      return null;
    }
  }

  List<Map<String, dynamic>> searchTokoLocally(
    List<Map<String, dynamic>> allToko,
    String query,
  ) {
    if (query.trim().isEmpty) return allToko;
    final q = query.toLowerCase();
    return allToko.where((t) {
      final name = (t['nama_toko'] ?? '').toString().toLowerCase();
      return name.contains(q);
    }).toList();
  }

  List<Map<String, dynamic>> filterByPlatform(
    List<Map<String, dynamic>> list,
    String? platformName,
  ) {
    if (platformName == null || platformName.isEmpty) return list;
    return list.where((t) {
      final platforms = (t['platform'] as List<dynamic>?) ?? [];
      return platforms.any((p) => p.toString() == platformName);
    }).toList();
  }

  List<Map<String, dynamic>> sortToko(
    List<Map<String, dynamic>> list,
    String filter,
  ) {
    final sorted = List<Map<String, dynamic>>.from(list);
    switch (filter) {
      case 'Populer':
        sorted.sort((a, b) =>
            (b['review_count'] as int? ?? 0).compareTo(a['review_count'] as int? ?? 0));
        break;
      case 'Terbaik':
        sorted.sort((a, b) {
          final ra = a['rating'] as num? ?? 0;
          final rb = b['rating'] as num? ?? 0;
          return rb.compareTo(ra);
        });
        break;
      case 'Terlengkap':
        sorted.sort((a, b) =>
            (b['total_layanan'] as int? ?? 0).compareTo(a['total_layanan'] as int? ?? 0));
        break;
      default:
        break;
    }
    return sorted;
  }
}
