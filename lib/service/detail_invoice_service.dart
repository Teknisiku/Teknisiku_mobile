import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:teknisiku/service/auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class DetailInvoiceService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  Future<Map<String, dynamic>?> getDetailInvoice(String idTransaksi) async {
    final String? token = AuthService.accessToken;
    if (token == null) return null;

    final cleanToken = token.replaceAll('"', '').trim();
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $cleanToken',
    };

    try {
      // 1. Ambil data transaksi utama
      final resTransaksi = await http.get(
        Uri.parse("$gatewayUrl/transaksi/$idTransaksi"),
        headers: headers,
      );

      // 2. Ambil detail jasa + produk
      final resDetail = await http.get(
        Uri.parse("$gatewayUrl/detail-transaksi/filter?id_transaksi=$idTransaksi"),
        headers: headers,
      );

      // 3. Ambil gambar konsultasi
      final resGambar = await http.get(
        Uri.parse("$gatewayUrl/gambar-konsultasi/transaksi/$idTransaksi"),
        headers: headers,
      );

      if (resTransaksi.statusCode == 200) {
        final transaksiBody = json.decode(resTransaksi.body);

        print("===== TRANSAKSI BODY =====");
        print(jsonEncode(transaksiBody));

        // ─── FIX UTAMA ─────────────────────────────────────────────────────────
        // Backend mengembalikan { "detail_list": [...] }, bukan array langsung.
        // Kita harus ambil key 'detail_list' dari dalam object-nya.
        List detailList = [];
        if (resDetail.statusCode == 200) {
          final detailBody = json.decode(resDetail.body);
          if (detailBody is Map && detailBody.containsKey('detail_list')) {
            detailList = detailBody['detail_list'] as List? ?? [];
          } else if (detailBody is List) {
            detailList = detailBody;
          }
        }
        // ───────────────────────────────────────────────────────────────────────

        List gambarList = [];
        if (resGambar.statusCode == 200) {
          final gambarBody = json.decode(resGambar.body);
          gambarList = gambarBody is List ? gambarBody : [];
        }

        final Map<String, dynamic> dataTransaksi = (transaksiBody is List)
            ? (transaksiBody.isNotEmpty ? transaksiBody[0] : {})
            : transaksiBody as Map<String, dynamic>;

        return {
          ...dataTransaksi,
          'detail_list': detailList,
          'gambar_konsultasi': gambarList,
        };
      }
    } catch (e) {
      print("DEBUG EXCEPTION DetailInvoiceService: $e");
    }
    return null;
  }
}