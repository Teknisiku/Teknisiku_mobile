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

  String get _baseUrlClean {
    if (_baseUrl.endsWith('/')) {
      return _baseUrl.substring(0, _baseUrl.length - 1);
    }
    return _baseUrl;
  }

  // GET cabang milik owner yang login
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
            .map((e) {
              final mapData = Map<String, dynamic>.from(e);
              if (mapData['id_cabang'] != null) {
                mapData['id_cabang'] = mapData['id_cabang'].toString();
              }
              return mapData;
            })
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

  // GET produk by cabang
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
            .where((p) => p.idCabang.toString() == idCabang.toString())
            .toList();
        print('DEBUG getProdukByCabang: ${filtered.length} produk');
        return filtered;
      }
      return [];
    } catch (e) {
      print('ERROR getProdukByCabang: $e');
      return [];
    }
  }

  // GET semua produk
  Future<List<KatalogProdukModel>> getAllProduk() async {
    try {
      final token = await _getToken();
      if (token == null) return [];

      final response = await http.get(
        Uri.parse('$_baseUrlClean/katalog-produk'),
        headers: _headers(token),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((e) => KatalogProdukModel.fromJson(e)).toList();
      }
      return [];
    } catch (e) {
      print('ERROR getAllProduk: $e');
      return [];
    }
  }

  // POST tambah produk ke SEMUA cabang milik owner (FIXED TOKEN & MULTI-IMAGE)
  Future<bool> tambahProdukSemuaCabang({
    required List<String> idCabangList,
    required String namaProduk,
    required String deskripsi,
    required double estimasiHarga,
    required int stok,
    required String statusProduk,
    required String garansi,
    required List<Uint8List> gambarBytesList,
    required List<String> gambarExtList,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) return false;

      bool semuaBerhasil = true;

      for (final idCabang in idCabangList) {
        final request = http.MultipartRequest(
          'POST',
          Uri.parse('$_baseUrlClean/katalog-produk'),
        );

        // PERBAIKAN: Gunakan _headers() agar token terkirim dengan format valid
        request.headers.addAll(_headers(token));

        request.fields['id_cabang'] = idCabang;
        request.fields['nama_produk'] = namaProduk;
        request.fields['deskripsi'] = deskripsi;
        request.fields['estimasi_harga'] = estimasiHarga.toString();
        request.fields['stok'] = stok.toString();
        request.fields['status_produk'] = statusProduk;
        request.fields['garansi'] = garansi;

        // Loop kirim gambar (Gunakan key 'gambar' sesuai backend)
        for (int i = 0; i < gambarBytesList.length; i++) {
          final ext = gambarExtList[i];
          request.files.add(http.MultipartFile.fromBytes(
            'gambar', 
            gambarBytesList[i],
            filename: 'produk_${i}_${DateTime.now().millisecondsSinceEpoch}.$ext',
          ));
        }

        final streamed = await request.send();
        final body = await streamed.stream.bytesToString();

        print('DEBUG tambahProduk cabang $idCabang status: ${streamed.statusCode}');
        print('DEBUG tambahProduk cabang $idCabang body: $body');

        if (streamed.statusCode != 200 && streamed.statusCode != 201) {
          semuaBerhasil = false;
        }
      }

      return semuaBerhasil;
    } catch (e) {
      print('ERROR tambahProdukSemuaCabang: $e');
      return false;
    }
  }

  // PATCH update produk di SEMUA cabang (FIXED BAD STATE NO ELEMENT & TOKEN)
  Future<bool> updateProdukSemuaCabang({
    required String idProdukUtama,
    required List<String> idCabangList,
    required String namaProdukLama,
    required String namaProduk,
    required String deskripsi,
    required double estimasiHarga,
    required String statusProduk,
    required String garansi,
    required List<Uint8List> gambarBytesList,
    required List<String> gambarExtList,
    required List<String> gambarLamaTetapList,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) return false;

      final semuaProduk = await getAllProduk();

      final produkTerkait = semuaProduk
          .where((p) =>
              p.namaProduk == namaProdukLama &&
              idCabangList.contains(p.idCabang))
          .toList();

      final idSet = produkTerkait.map((p) => p.idKatalogProduk).toSet();
      idSet.add(idProdukUtama);

      bool semuaBerhasil = true;

      for (final idProduk in idSet) {
        // PERBAIKAN: Try-catch aman agar terhindar dari eror 'Bad state: No element'
        KatalogProdukModel produkIni;
        try {
          produkIni = semuaProduk.firstWhere(
            (p) => p.idKatalogProduk.toString() == idProduk.toString()
          );
        } catch (_) {
          try {
            produkIni = semuaProduk.firstWhere(
              (p) => p.idKatalogProduk.toString() == idProdukUtama.toString()
            );
          } catch (_) {
            produkIni = KatalogProdukModel(
              idKatalogProduk: idProduk,
              idCabang: '',
              namaProduk: namaProduk,
              deskripsi: deskripsi,
              estimasiHarga: estimasiHarga,
              stok: 0,
              statusProduk: statusProduk,
              garansi: garansi,
              gambar: '',
            );
          }
        }

        final request = http.MultipartRequest(
          'PATCH',
          Uri.parse('$_baseUrlClean/katalog-produk/$idProduk'),
        );

        // PERBAIKAN: Gunakan _headers() agar token terkirim dengan format valid
        request.headers.addAll(_headers(token));

        request.fields['nama_produk'] = namaProduk;
        request.fields['deskripsi'] = deskripsi;
        request.fields['estimasi_harga'] = estimasiHarga.toString();
        request.fields['stok'] = produkIni.stok.toString();
        request.fields['status_produk'] = statusProduk;
        request.fields['garansi'] = garansi;
        
        // Kirim list gambar lama dalam bentuk JSON String
        request.fields['gambar_lama_tetap'] = json.encode(gambarLamaTetapList);

        // Tambahkan file gambar baru jika ada
        for (int i = 0; i < gambarBytesList.length; i++) {
          final ext = gambarExtList[i];
          request.files.add(http.MultipartFile.fromBytes(
            'gambar',
            gambarBytesList[i],
            filename: 'produk_new_${i}_${DateTime.now().millisecondsSinceEpoch}.$ext',
          ));
        }

        final streamed = await request.send();
        final body = await streamed.stream.bytesToString();

        print('DEBUG updateProduk URL: $_baseUrlClean/katalog-produk/$idProduk');
        print('DEBUG updateProduk $idProduk status: ${streamed.statusCode}');
        print('DEBUG updateProduk $idProduk body: $body');

        if (streamed.statusCode != 200 && streamed.statusCode != 201) {
          semuaBerhasil = false;
        }
      }

      return semuaBerhasil;
    } catch (e) {
      print('ERROR updateProdukSemuaCabang: $e');
      return false;
    }
  }

  // DELETE hapus produk di SEMUA cabang
  Future<bool> hapusProdukSemuaCabang({
    required String idProdukUtama,
    required List<String> idCabangList,
    required String namaProduk,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) return false;

      final semuaProduk = await getAllProduk();

      final produkTerkait = semuaProduk
          .where((p) =>
              p.namaProduk == namaProduk &&
              idCabangList.contains(p.idCabang))
          .toList();

      final idSet = produkTerkait.map((p) => p.idKatalogProduk).toSet();
      idSet.add(idProdukUtama);

      bool semuaBerhasil = true;

      for (final idProduk in idSet) {
        print('DEBUG hapusProduk id: $idProduk');
        print('DEBUG hapusProduk URL: $_baseUrlClean/katalog-produk/$idProduk');

        final response = await http.delete(
          Uri.parse('$_baseUrlClean/katalog-produk/$idProduk'),
          headers: _headers(token),
        );

        print('DEBUG hapusProduk status: ${response.statusCode}');
        print('DEBUG hapusProduk body: ${response.body}');

        if (response.statusCode != 200 && response.statusCode != 204) {
          semuaBerhasil = false;
        }
      }

      return semuaBerhasil;
    } catch (e) {
      print('ERROR hapusProdukSemuaCabang: $e');
      return false;
    }
  }

  // DELETE hapus 1 produk
  Future<bool> hapusProduk(String id) async {
    try {
      final token = await _getToken();
      if (token == null) return false;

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