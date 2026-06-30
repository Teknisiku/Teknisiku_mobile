import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';

class FavoritService {
  final _supabase = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> getFavoritSaya() async {
    try {
      final idUser = AuthService.currentUserProfile?['id_user'];
      if (idUser == null) {
        debugPrint("❌ [getFavoritSaya]: idUser tidak ditemukan di session.");
        return [];
      }

      // 1. Ambil semua id_cabang yang disukai oleh user aktif
      final responseFavorit = await _supabase
          .from('favorit_cabang')
          .select('id, id_user, id_cabang')
          .eq('id_user', idUser);

      if (responseFavorit is! List || responseFavorit.isEmpty) {
        return [];
      }

      List<Map<String, dynamic>> listHasilAkhir = [];

      // 2. Lakukan perulangan untuk mengambil detail nama dan gambar langsung dari tabel cabang
      for (var item in responseFavorit) {
        final idCabang = item['id_cabang'];
        
        if (idCabang != null) {
          try {
            final dataCabang = await _supabase
                .from('cabang')
                .select('nama_cabang, alamat_lengkap, gambar, koordinat_gps')
                .eq('id_cabang', idCabang)
                .maybeSingle();

            // Gabungkan data agar strukturnya datar (flat) dan mudah dibaca oleh UI
            if (dataCabang != null) {
              listHasilAkhir.add({
                'id': item['id'],
                'id_user': item['id_user'],
                'id_cabang': idCabang,
                'nama_cabang': dataCabang['nama_cabang'] ?? 'Nama tidak tersedia',
                'gambar': dataCabang['gambar'],
                'koordinat_gps': dataCabang['koordinat_gps'],
              });
            } else {
              // Jika RLS mengunci total, tampilkan status ID untuk mempermudah pelacakan database
              listHasilAkhir.add({
                'id': item['id'],
                'id_user': item['id_user'],
                'id_cabang': idCabang,
                'nama_cabang': 'Cabang terproteksi (ID: ${idCabang.toString().substring(0, 5)}...)',
              });
            }
          } catch (errCabang) {
            debugPrint("❌ Gagal membaca detail cabang ID $idCabang: $errCabang");
          }
        }
      }

      return listHasilAkhir;
    } catch (e) {
      debugPrint("❌ [getFavoritSaya] Global Error: $e");
      return [];
    }
  }

  Future<bool> tambahFavorit(String idCabang) async {
    try {
      final idUser = AuthService.currentUserProfile?['id_user'];
      if (idUser == null) return false;

      await _supabase
          .from('favorit_cabang')
          .insert({ 'id_user': idUser, 'id_cabang': idCabang.trim() });

      return true;
    } catch (e) {
      debugPrint("❌ [tambahFavorit] Error: $e");
      return false;
    }
  }

  Future<bool> hapusFavorit(String idCabang) async {
    try {
      final idUser = AuthService.currentUserProfile?['id_user'];
      if (idUser == null) return false;

      await _supabase
          .from('favorit_cabang')
          .delete()
          .eq('id_user', idUser)
          .eq('id_cabang', idCabang.trim());

      return true;
    } catch (e) {
      debugPrint("❌ [hapusFavorit] Error: $e");
      return false;
    }
  }
}