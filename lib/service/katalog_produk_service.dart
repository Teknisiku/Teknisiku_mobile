import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teknisiku/models/katalog_produk_model.dart';
import 'package:teknisiku/service/auth_service.dart';

class KatalogProdukService {
  final String _baseUrl = dotenv.env['GATEWAY_URL'] ?? '';

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer ${token.replaceAll('"', '').trim()}',
        'Accept': 'application/json',
      };

  // Helper untuk membersihkan slash di akhir base URL agar rute tidak double slash (//)
  String get _baseUrlClean {
    if (_baseUrl.endsWith('/')) {
      return _baseUrl.substring(0, _baseUrl.length - 1);
    }
    return _baseUrl;
  }

  // GET cabang milik owner yang login (filter by id_owner)
  Future<List<Map<String, dynamic>>> getCabangOwner() async {
    try {
      final token = await _getToken();
      if (token == null) return [];

      final idOwner = AuthService.currentUserProfile?['id_user']?.toString();
      if (idOwner == null) {
        print('ERROR getCabangOwner: id_user null');
        return [];
      }

      final response = await http.get(
        Uri.parse('$_baseUrlClean/cabang'),
        headers: _headers(token),
      );

      print('DEBUG getCabangOwner status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final filtered = data
            .map((e) => Map<String, dynamic>.from(e))
            .where((c) => c['id_owner']?.toString() == idOwner)
            .toList();
        print('DEBUG getCabangOwner filtered: ${filtered.length} cabang');
        return filtered;
      }
      return [];
    } catch (e) {
      print('ERROR getCabangOwner: $e');
      return [];
    }
  }

  // GET produk by cabang (filter client-side by id_cabang)
  Future<List<KatalogProdukModel>> getProdukByCabang(String idCabang) async {
    try {
      final token = await _getToken();
      if (token == null) return [];

      final response = await http.get(
        Uri.parse('$_baseUrlClean/katalog-produk'),
        headers: _headers(token),
      );

      print('DEBUG getProdukByCabang status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final filtered = data
            .map((e) => KatalogProdukModel.fromJson(e))
            .where((p) => p.idCabang == idCabang)
            .toList();
        print('DEBUG getProdukByCabang filtered: ${filtered.length} produk');
        return filtered;
      }
      return [];
    } catch (e) {
      print('ERROR getProdukByCabang: $e');
      return [];
    }
  }

  // POST tambah produk (multipart/form-data)
  Future<bool> tambahProduk({
    required String idCabang,
    required String namaProduk,
    required String deskripsi,
    required double estimasiHarga,
    required int stok,
    required String statusProduk,
    required String garansi,
    Uint8List? gambarBytes,
    String? gambarExt,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) return false;

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrlClean/katalog-produk'),
      );

      request.headers['Authorization'] =
          'Bearer ${token.replaceAll('"', '').trim()}';
      request.headers['Accept'] = 'application/json';

      request.fields['id_cabang'] = idCabang;
      request.fields['nama_produk'] = namaProduk;
      request.fields['deskripsi'] = deskripsi;
      request.fields['estimasi_harga'] = estimasiHarga.toString();
      request.fields['stok'] = stok.toString();
      request.fields['status_produk'] = statusProduk;
      request.fields['garansi'] = garansi;

      if (gambarBytes != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'gambar',
          gambarBytes,
          filename: 'produk.${gambarExt ?? 'jpg'}',
        ));
      }

      final streamed = await request.send();
      final body = await streamed.stream.bytesToString();

      print('DEBUG tambahProduk status: ${streamed.statusCode}');
      print('DEBUG tambahProduk body: $body');

      return streamed.statusCode == 200 || streamed.statusCode == 201;
    } catch (e) {
      print('ERROR tambahProduk: $e');
      return false;
    }
  }

  // 🛠️ SEKARANG SUDAH FIX RELEVAN DENGAN BACKEND EXPRESS-MU
  // PATCH update produk (multipart/form-data)
  Future<bool> updateProduk({
    required String id,
    required String namaProduk,
    required String deskripsi,
    required double estimasiHarga,
    required int stok,
    required String statusProduk,
    required String garansi,
    Uint8List? gambarBytes,
    String? gambarExt,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) return false;

      // 1. Mengubah method dari 'POST' menjadi 'PATCH' sesuai dekorator backend router.patch()
      // 2. Mengubah rute URL dari '/katalog-produk/update/$id' menjadi langsung '/katalog-produk/$id'
      final request = http.MultipartRequest(
        'PATCH',
        Uri.parse('$_baseUrlClean/katalog-produk/$id'),
      );

      request.headers['Authorization'] =
          'Bearer ${token.replaceAll('"', '').trim()}';
      request.headers['Accept'] = 'application/json';

      request.fields['nama_produk'] = namaProduk;
      request.fields['deskripsi'] = deskripsi;
      request.fields['estimasi_harga'] = estimasiHarga.toString();
      request.fields['stok'] = stok.toString();
      request.fields['status_produk'] = statusProduk;
      request.fields['garansi'] = garansi;

      // Karena backend menggunakan penanganan `if (req.file)`, ini aman dikosongkan jika user tidak ganti gambar
      if (gambarBytes != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'gambar',
          gambarBytes,
          filename: 'produk.${gambarExt ?? 'jpg'}',
        ));
      }

      final streamed = await request.send();
      final body = await streamed.stream.bytesToString();

      print('DEBUG updateProduk status: ${streamed.statusCode}');
      print('DEBUG updateProduk body: $body');

      // Express mengembalikan kode status 200 saat modifikasi data via Supabase sukses
      return streamed.statusCode == 200;
    } catch (e) {
      print('ERROR updateProduk: $e');
      return false;
    }
  }

  // DELETE hapus produk
  Future<bool> hapusProduk(String id) async {
    try {
      final token = await _getToken();
      if (token == null) {
        print('ERROR hapusProduk: token null');
        return false;
      }

      print('DEBUG hapusProduk id: $id');
      print('DEBUG hapusProduk url: $_baseUrlClean/katalog-produk/$id');

      final response = await http.delete(
        Uri.parse('$_baseUrlClean/katalog-produk/$id'),
        headers: _headers(token),
      );

      print('DEBUG hapusProduk status: ${response.statusCode}');
      print('DEBUG hapusProduk body: ${response.body}');

      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      print('ERROR hapusProduk: $e');
      return false;
    }
  }
}