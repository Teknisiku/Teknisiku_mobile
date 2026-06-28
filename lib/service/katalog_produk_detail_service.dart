import 'package:supabase_flutter/supabase_flutter.dart';

class KatalogProdukDetailService {
  final _supabase = Supabase.instance.client;

  // GET gambar carousel dari katalog_produk_gambar
  Future<List<String>> getGambarProduk(String idKatalogProduk) async {
    try {
      final List<Map<String, dynamic>> response = await _supabase
          .from('katalog_produk_gambar')
          .select('url_gambar')
          .eq('id_katalog_produk', idKatalogProduk)
          .order('created_at', ascending: true);

      return response
          .map((e) => e['url_gambar']?.toString() ?? '')
          .where((url) => url.isNotEmpty)
          .toList();
    } catch (e) {
      print('ERROR getGambarProduk: $e');
      return [];
    }
  }

  // GET total terjual dari detail_transaksi join transaksi status selesai
  Future<int> getTotalTerjual(String idKatalogProduk) async {
    try {
      final List<Map<String, dynamic>> response = await _supabase
          .from('detail_transaksi')
          .select('jumlah, transaksi!inner(status_servis)')
          .eq('id_katalog_produk', idKatalogProduk)
          .eq('transaksi.status_servis', 'selesai');

      int total = 0;
      for (final item in response) {
        total += (item['jumlah'] as num? ?? 0).toInt();
      }
      return total;
    } catch (e) {
      print('ERROR getTotalTerjual: $e');
      return 0;
    }
  }

  // GET list transaksi yang memiliki produk ini + review
  Future<List<Map<String, dynamic>>> getTransaksiProduk(
      String idKatalogProduk) async {
    try {
      final List<Map<String, dynamic>> response = await _supabase
          .from('detail_transaksi')
          .select('''
            id_detail_transaksi,
            jumlah,
            harga_produk,
            created_at,
            transaksi!inner(
              id_transaksi,
              id_user,
              status_servis,
              tanggal_order,
              total_bayar,
              skor_review,
              komentar_review,
              gambar_review,
              pengguna:id_user (
                nama,
                gambar_profile
              )
            )
          ''')
          .eq('id_katalog_produk', idKatalogProduk)
          .order('created_at', ascending: false);

      return response;
    } catch (e) {
      print('ERROR getTransaksiProduk: $e');
      return [];
    }
  }

  // UPDATE status produk di semua cabang via Supabase langsung
  Future<bool> updateStatusProdukSemuaCabang({
    required String namaProduk,
    required List<String> idCabangList,
    required bool isAktif,
  }) async {
    try {
      // Validasi awal agar tidak mengeksekusi array kosong
      if (idCabangList.isEmpty) return false;

      final statusBaru = isAktif ? 'aktif' : 'nonaktif';

      await _supabase
          .from('katalog_produk')
          .update({'status_produk': statusBaru})
          .eq('nama_produk', namaProduk)
          .inFilter('id_cabang', idCabangList); // Menggunakan .inFilter bawaan Supabase Dart v2

      print('DEBUG updateStatus: $statusBaru untuk $namaProduk di ${idCabangList.length} cabang');
      return true;
    } catch (e) {
      print('ERROR updateStatusProduk: $e');
      return false;
    }
  }
}