import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:teknisiku/service/auth_service.dart';

class OwnerDashboardService {
  final _supabase = Supabase.instance.client;

  Future<Map<String, dynamic>> getDashboardData() async {
    try {
      final user = AuthService.currentUserProfile;
      final ownerId = user?['id_user'] ?? user?['id'];
      
      if (ownerId == null) {
        return _emptyData();
      }

      // 1. Dapatkan daftar cabang berdasarkan id_owner langsung dari Supabase
      // Bypass API Gateway agar lebih cepat dan langsung (langsung count & query)
      final daftarCabangRaw = await _supabase
          .from('cabang')
          .select('*, toko:id_toko(nama_toko, logo_toko, deskripsi)')
          .eq('id_owner', ownerId)
          .order('created_at', ascending: true);
          
      if (daftarCabangRaw.isEmpty) {
        return _emptyData();
      }

      final List<dynamic> daftarCabang = List.from(daftarCabangRaw);
      
      // Cabang pusat adalah cabang pertama yang dibuat (karena diurutkan ascending)
      final cabangPusatId = daftarCabang.first['id_cabang']?.toString() ?? daftarCabang.first['id']?.toString() ?? '';

      // 2. Ambil list ID cabang untuk query teknisi (Total Teknisi diambil dari SEMUA cabang)
      List<String> cabangIds = daftarCabang.map((e) => (e['id_cabang'] ?? e['id']).toString()).toList();
      
      // 3. Ambil data Teknisi, Produk, dan Jasa secara paralel langsung dari database
      final responses = await Future.wait([
        _supabase.from('teknisi').select('id_user, id_teknisi, id_cabang, deskripsi, status_aktif, ijazah, sertifikat, ktp, pengguna(id_user, nama, no_telp, gambar_profile, email), cabang(nama_cabang)').inFilter('id_cabang', cabangIds),
        
        if (cabangPusatId.isNotEmpty) 
          // Perbaikan nama tabel menjadi katalog_produk
          _supabase.from('katalog_produk').select('id_katalog_produk').eq('id_cabang', cabangPusatId)
        else Future.value([]),
        
        if (cabangPusatId.isNotEmpty)
          // Perbaikan nama tabel menjadi katalog_jasa
          _supabase.from('katalog_jasa').select('id_katalog_jasa').eq('id_cabang', cabangPusatId)
        else Future.value([]),
      ]);
      
      final teknisiData = responses[0] as List<dynamic>;
      final produkData = responses[1] as List<dynamic>;
      final jasaData = responses[2] as List<dynamic>;

      // 4. Ambil Rating & Review via API Gateway untuk mem-bypass RLS tabel transaksi
      try {
        final token = AuthService.accessToken?.replaceAll('"', '').trim() ?? '';
        final gatewayUrl = dotenv.env['GATEWAY_URL'] ?? 'http://10.0.2.2:3000/api';
        
        final res = await http.get(
          Uri.parse('$gatewayUrl/cabang/owner/$ownerId'), 
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          }
        );

        if (res.statusCode == 200) {
          final decoded = json.decode(res.body);
          final List<dynamic> gatewayData = decoded['data'] ?? [];
          for (var c in daftarCabang) {
            String idCb = (c['id_cabang'] ?? c['id']).toString();
            final match = gatewayData.firstWhere(
              (element) => element['id_cabang'] == idCb, 
              orElse: () => null
            );
            if (match != null) {
              c['rating'] = match['rating']?.toString() ?? '0';
              c['review_count'] = match['review_count']?.toString() ?? '0';
            } else {
              c['rating'] = '0';
              c['review_count'] = '0';
            }
            c['teknisi_aktif_count'] = teknisiData.where((t) => t['id_cabang'] == idCb && t['status_aktif'] == true).length;
          }
        } else {
           for (var c in daftarCabang) {
              c['rating'] = '0';
              c['review_count'] = '0';
              c['teknisi_aktif_count'] = teknisiData.where((t) => t['id_cabang'] == (c['id_cabang'] ?? c['id']).toString() && t['status_aktif'] == true).length;
           }
        }
      } catch (e) {
        debugPrint("Error fetching reviews via gateway: $e");
        for (var c in daftarCabang) {
           c['rating'] = '0';
           c['review_count'] = '0';
           c['teknisi_aktif_count'] = teknisiData.where((t) => t['id_cabang'] == (c['id_cabang'] ?? c['id']).toString() && t['status_aktif'] == true).length;
        }
      }
      
      return {
        'total_cabang': daftarCabang.length,
        'total_teknisi': teknisiData.length,
        'total_produk': produkData.length,
        'total_jasa': jasaData.length,
        'cabang_list': daftarCabang, 
        'teknisi_list': teknisiData, 
      };
      
    } catch (e) {
      debugPrint("DEBUG ERROR OwnerDashboardService: $e");
      return _emptyData();
    }
  }

  Map<String, dynamic> _emptyData() {
    return {
      'total_cabang': 0,
      'total_teknisi': 0,
      'total_produk': 0,
      'total_jasa': 0,
      'cabang_list': [],
      'teknisi_list': [],
    };
  }
}
