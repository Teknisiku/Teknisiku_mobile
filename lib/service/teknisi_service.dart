import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TeknisiService {
  final _supabase = Supabase.instance.client;

  Future<Map<String, dynamic>?> getDetailTeknisi(String idTeknisi) async {
    try {
      Map<String, dynamic>? teknisiRaw;

      // 1. AMBIL DATA UTAMA DARI TABEL 'TEKNISI' (SUDAH FIX)
      try {
        teknisiRaw = await _supabase
            .from('teknisi')
            .select('*')
            .eq('id_teknisi', idTeknisi)
            .maybeSingle();
      } catch (e) {
        debugPrint("ℹ️ Log Error id_teknisi: $e");
      }

      // Fallback jika idTeknisi yang dikirim ternyata adalah id_user
      if (teknisiRaw == null) {
        try {
          teknisiRaw = await _supabase
              .from('teknisi')
              .select('*')
              .eq('id_user', idTeknisi)
              .maybeSingle();
        } catch (e) {
          debugPrint("ℹ️ Log Error id_user: $e");
        }
      }

      debugPrint("🔍 [Hasil Akhir Query Utama] teknisiRaw: $teknisiRaw");

      if (teknisiRaw == null) return null;

      final String idCabang = teknisiRaw['id_cabang']?.toString() ?? '';
      final String idUserDariTeknisi = teknisiRaw['id_user']?.toString() ?? '';

      // 2. AMBIL DATA PENGGUNA (UNTUK NOMOR TELEPON & FOTO) (SUDAH FIX)
      Map<String, dynamic> penggunaRaw = {};
      
      // Jalur A: Cari berdasarkan id_user yang ada di dalam record teknisi
      if (idUserDariTeknisi.isNotEmpty) {
        try {
          final resultPengguna = await _supabase
              .from('pengguna')
              .select('nama, email, no_telp, gambar_profile')
              .eq('id_user', idUserDariTeknisi)
              .maybeSingle();
          if (resultPengguna != null) penggunaRaw = resultPengguna;
        } catch (e) {
          debugPrint("❌ Gagal ambil data pengguna Jalur A: $e");
        }
      }

      // Jalur B (Fallback): Cari langsung menggunakan parameter idTeknisi yang dioper
      if (penggunaRaw.isEmpty) {
        try {
          final resultPenggunaFallback = await _supabase
              .from('pengguna')
              .select('nama, email, no_telp, gambar_profile')
              .eq('id_user', idTeknisi)
              .maybeSingle();
          if (resultPenggunaFallback != null) penggunaRaw = resultPenggunaFallback;
        } catch (e) {
          debugPrint("❌ Gagal ambil data pengguna Jalur B: $e");
        }
      }

      // 3. AMBIL DATA CABANG (UNTUK KOORDINAT MAPS & ALAMAT) (SUDAH FIX)
      Map<String, dynamic> cabangRaw = {};
      if (idCabang.isNotEmpty) {
        try {
          final resultCabang = await _supabase
              .from('cabang')
              .select('nama_cabang, alamat_lengkap, koordinat_gps') 
              .eq('id_cabang', idCabang)
              .maybeSingle();
          cabangRaw = resultCabang ?? {};
        } catch (e) {
          debugPrint("❌ Gagal ambil data cabang: $e");
        }
      }

      // 4. REVISI: AMBIL DATA JAM OPERASIONAL (BANYAK BARIS / MULTIPLE ROWS)
      List<dynamic> jamOperasionalList = [];
      String jamOperasionalFormatted = '08:00 - 17:00'; // Default text ringkas
      
      if (idCabang.isNotEmpty) {
        try {
          // Menghapus .maybeSingle() agar Supabase sukses mengembalikan ke-7 baris data (List)
          final List<dynamic> resultJam = await _supabase
              .from('jam_operasional')
              .select('*')
              .eq('id_cabang', idCabang);
              
          if (resultJam.isNotEmpty) {
            jamOperasionalList = resultJam;
            
            // Ambil sampel baris pertama untuk teks rangkuman di subtitel dropdown UI
            final firstRow = resultJam.first;
            final buka = firstRow['jam_buka']?.toString().substring(0, 5) ?? 
                         firstRow['buka']?.toString().substring(0, 5) ?? '08:00';
            final tutup = firstRow['jam_tutup']?.toString().substring(0, 5) ?? 
                          firstRow['tutup']?.toString().substring(0, 5) ?? '17:00';
            jamOperasionalFormatted = "$buka - $tutup";
          }
        } catch (e) {
          debugPrint("ℹ️ Gagal mengambil tabel jam_operasional: $e. Mengaktifkan waktu default.");
        }
      }

      // GABUNGKAN SELURUH HASIL QUERY MENJADI SATU MAP SIAP PAKAI DI UI
      return {
        ...Map<String, dynamic>.from(teknisiRaw),
        'deskripsi': (teknisiRaw['deskripsi'] == 'string' || teknisiRaw['deskripsi'] == null)
            ? 'Belum ada deskripsi profil dari teknisi.' 
            : teknisiRaw['deskripsi'],
        '_pengguna': penggunaRaw,
        '_cabang': cabangRaw,
        'jam_operasional_list': jamOperasionalList, // Data 7 hari asli dikirim ke UI
        'jam_operasional_formatted': jamOperasionalFormatted, 
      };
    } catch (e) {
      debugPrint("❌ [getDetailTeknisi] Exception Fatal Utama: $e");
      return null;
    }
  }
}