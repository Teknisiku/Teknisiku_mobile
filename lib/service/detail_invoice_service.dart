import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:teknisiku/service/auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class DetailInvoiceService {
  // Tetap di port 3000 (langsung ke Node.js)
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  Future<Map<String, dynamic>?> getDetailInvoice(String idTransaksi) async {
    final String? token = AuthService.accessToken;
    if (token == null) return null;
    
    final cleanToken = token.replaceAll('"', '').trim();
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $cleanToken'
    };

    try {
      // Pastikan endpoint di Node.js ini sudah ada
      final resTransaksi = await http.get(
        Uri.parse("$gatewayUrl/transaksi/$idTransaksi"), 
        headers: headers
      );

      // Ambil detail item/jasa
      final resDetail = await http.get(
        Uri.parse("$gatewayUrl/detail-transaksi/filter?id_transaksi=$idTransaksi"), 
        headers: headers
      );

      // Ambil gambar konsultasi
      final resGambar = await http.get(
        Uri.parse("$gatewayUrl/gambar-konsultasi/transaksi/$idTransaksi"),
        headers: headers
      );

      if (resTransaksi.statusCode == 200) {
        final transaksiBody = json.decode(resTransaksi.body);
        final detailsBody = resDetail.statusCode == 200 ? json.decode(resDetail.body) : [];
        final gambarBody = resGambar.statusCode == 200 ? json.decode(resGambar.body) : [];

        final Map<String, dynamic> dataTransaksi = (transaksiBody is List) 
            ? (transaksiBody.isNotEmpty ? transaksiBody[0] : {}) 
            : transaksiBody;

        return {
          ...dataTransaksi,
          'detail_list': detailsBody, 
          'gambar_konsultasi': gambarBody,
        };
      }
    } catch (e) {
      print("DEBUG EXCEPTION: $e");
    }
    return null;
  }
}