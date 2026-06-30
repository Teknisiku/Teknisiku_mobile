import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:teknisiku/service/auth_service.dart';

class CabangOwnerService {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  Future<List<dynamic>> getDaftarCabang({String? searchQuery}) async {
    final token = AuthService.accessToken;
    final user = AuthService.currentUserProfile;
    final ownerId = user?['id_user'] ?? user?['id'];
    
    if (token == null || ownerId == null) return [];
    
    try {
      final cleanToken = token.replaceAll('"', '').trim();
      // Menggunakan endpoint khusus owner agar hanya menampilkan cabang miliknya
      String url = "$gatewayUrl/cabang/owner/$ownerId";
      
      final response = await http.get(
        Uri.parse(url), 
        headers: {'Authorization': 'Bearer $cleanToken'}
      );
      
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        List<dynamic> data = [];
        
        if (decoded is List) {
          data = decoded;
        } else if (decoded is Map && decoded['data'] != null) {
          data = decoded['data'];
        }
        
        // Filter pencarian lokal jika ada searchQuery (opsional, karena endpoint owner mungkin belum support ?search)
        if (searchQuery != null && searchQuery.isNotEmpty) {
          data = data.where((item) {
            final nama = (item['nama_cabang'] ?? '').toString().toLowerCase();
            final alamat = (item['alamat_lengkap'] ?? '').toString().toLowerCase();
            final query = searchQuery.toLowerCase();
            return nama.contains(query) || alamat.contains(query);
          }).toList();
        }
        
        return data;
      }
    } catch (e) { 
      debugPrint("DEBUG ERROR getDaftarCabang: $e"); 
    }
    return [];
  }
}