import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:teknisiku/service/auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class TeknisiAntrianService {
  static final TeknisiAntrianService _instance =
      TeknisiAntrianService._internal();
  factory TeknisiAntrianService() => _instance;
  TeknisiAntrianService._internal();

  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  Future<List<Map<String, dynamic>>> getAntrian() async {
    try {
      final String? token = AuthService.accessToken;
      if (token == null) {
        print('DEBUG: token null');
        return [];
      }
      final cleanToken = token.replaceAll('"', '').trim();

      // ── PERBAIKAN BUG 1: Pakai endpoint khusus teknisi ──
      // Endpoint ini sudah otomatis filter by id_teknisi di backend
      final response = await http.get(
        Uri.parse("$gatewayUrl/transaksi/untuk-teknisi"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $cleanToken',
        },
      );

      print('DEBUG status code: ${response.statusCode}');

      if (response.statusCode == 403) {
        print('DEBUG: Akses ditolak - user bukan teknisi');
        return [];
      }

      if (response.statusCode == 404) {
        print('DEBUG: Data teknisi tidak ditemukan di tabel teknisi');
        return [];
      }

      if (response.statusCode != 200) {
        print('DEBUG response body: ${response.body}');
        return [];
      }

      final List<dynamic> raw = json.decode(response.body);
      print('DEBUG total transaksi dari backend: ${raw.length}');

      // ── PERBAIKAN BUG 2 & 3: TIDAK perlu filter manual ──
      // Backend /untuk-teknisi sudah handle:
      //   - Transaksi milik teknisi ini (by id_teknisi)
      //   - Transaksi menunggu tanpa teknisi (bisa diambil siapapun)
      //   - Exclude status selesai & dibatalkan
      final all =
          raw.map((e) => Map<String, dynamic>.from(e)).toList();

      // Hanya sort: menunggu tanpa teknisi paling atas, lalu terbaru
      all.sort((a, b) {
        final aTeknisi = a['id_teknisi']?.toString();
        final bTeknisi = b['id_teknisi']?.toString();
        final aStatus =
            (a['status_servis'] ?? '').toString().toLowerCase();
        final bStatus =
            (b['status_servis'] ?? '').toString().toLowerCase();

        final aBelum = aStatus == 'menunggu' &&
            (aTeknisi == null ||
                aTeknisi.isEmpty ||
                aTeknisi == 'null');
        final bBelum = bStatus == 'menunggu' &&
            (bTeknisi == null ||
                bTeknisi.isEmpty ||
                bTeknisi == 'null');

        if (aBelum && !bBelum) return -1;
        if (!aBelum && bBelum) return 1;

        final aTime =
            DateTime.tryParse(a['created_at']?.toString() ?? '') ??
                DateTime(0);
        final bTime =
            DateTime.tryParse(b['created_at']?.toString() ?? '') ??
                DateTime(0);
        return bTime.compareTo(aTime);
      });

      print('DEBUG total setelah sort: ${all.length}');
      return all;
    } catch (e) {
      print('DEBUG getAntrian ERROR: $e');
      return [];
    }
  }
}