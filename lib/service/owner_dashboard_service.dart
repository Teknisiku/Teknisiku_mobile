import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/cabangowner_service.dart';

class OwnerDashboardService {
  final _supabase = Supabase.instance.client;
  final CabangOwnerService _cabangOwnerService = CabangOwnerService();

  Future<Map<String, dynamic>> getDashboardData() async {
    try {
      final user = AuthService.currentUserProfile;
      final ownerId = user?['id_user'] ?? user?['id'];
      
      if (ownerId == null) {
        return _emptyData();
      }

      // 1. Dapatkan daftar cabang milik owner ini
      final daftarCabang = await _cabangOwnerService.getDaftarCabang();
      
      if (daftarCabang.isEmpty) {
        return _emptyData();
      }

      // 2. Ambil list ID cabang untuk query selanjutnya
      List<String> cabangIds = daftarCabang.map((e) => e['id_cabang'].toString()).toList();
      
      // 3. Ambil data Teknisi, Produk, dan Jasa berdasarkan cabang-cabang tersebut
      // Gunakan Future.wait untuk melakukan query paralel agar lebih cepat
      
      final responses = await Future.wait([
        _supabase.from('teknisi').select('id_teknisi, id_cabang, spesialisasi, pengguna(nama)').inFilter('id_cabang', cabangIds),
        _supabase.from('katalog_produk').select('id_produk, id_cabang').inFilter('id_cabang', cabangIds),
        _supabase.from('jasa').select('id_jasa, id_cabang').inFilter('id_cabang', cabangIds),
      ]);
      
      final teknisiData = responses[0] as List<dynamic>;
      final produkData = responses[1] as List<dynamic>;
      final jasaData = responses[2] as List<dynamic>;
      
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
