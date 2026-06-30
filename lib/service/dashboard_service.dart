import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:teknisiku/service/auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class DashboardService {
  static final DashboardService _instance = DashboardService._internal();
  factory DashboardService() => _instance;
  DashboardService._internal();

  // Gunakan 10.0.2.2 jika menggunakan emulator Android untuk akses localhost PC
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";
  final AuthService _authService = AuthService();

  Map<String, String>? _authHeaders() {
    final String? token = AuthService.accessToken;
    if (token == null) return null;
    final cleanToken = token.replaceAll('"', '').trim();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $cleanToken',
    };
  }

  /// ─── Fungsi: Brand Summary dari API (Rating & Review Asli) ───
  Future<List<Map<String, dynamic>>> getBrandSummary() async {
    try {
      final headers = _authHeaders();
      if (headers == null) return [];

      final response = await http.get(
        Uri.parse("$gatewayUrl/cabang/brand-summary"),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(json.decode(response.body));
      }
      return [];
    } catch (e) {
      print("DEBUG Brand Summary Error: $e");
      return [];
    }
  }

  /// ─── Fungsi: Mengambil Brand yang Sinkron dengan Tabel Toko Induk beserta Logonya ───
  /// Dipanggil ketika menekan tombol "Pelajari lebih lanjut" untuk masuk ke Detail Toko Page
  Future<List<Map<String, dynamic>>> getGroupedBrands() async {
    try {
      // Ambil data brand summary dari API (sudah include rating & review asli)
      final List<Map<String, dynamic>> brandSummary = await getBrandSummary();
      if (brandSummary.isEmpty) return [];

      final List<Map<String, dynamic>> uniqueBrands = [];
      final Set<String> seenStoreIds = {};

      for (var brand in brandSummary) {
        final String storeId = (brand['id_toko'] ?? '').toString();
        
        if (storeId.isNotEmpty && !seenStoreIds.contains(storeId)) {
          seenStoreIds.add(storeId);

          final Map<String, dynamic> brandWithDetails = Map<String, dynamic>.from(brand);

          // Nama toko dari API
          String rawName = (brand['nama_toko_asli'] ?? 'Unknown Store').toString();
          brandWithDetails['nama_toko_asli'] = rawName;

          // Logo dari API
          brandWithDetails['logo_toko'] = (brand['logo_toko'] ?? '').toString();

          // Rating & review asli sudah dari API
          // Pastikan selalu berupa string
          brandWithDetails['rating'] = (brand['rating'] ?? '0').toString();
          brandWithDetails['review_count'] = (brand['review_count'] ?? '0').toString();
          brandWithDetails['total_toko'] = (brand['total_cabang'] ?? '0').toString();
          brandWithDetails['deskripsi'] = (brand['deskripsi'] ?? '').toString();

          uniqueBrands.add(brandWithDetails);
        }
      }

      print("DEBUG SUCCESS: Berhasil mengambil ${uniqueBrands.length} Brand dengan rating asli.");
      return uniqueBrands;
    } catch (e) {
      print("DEBUG EXCEPTION Grouped Brands: $e");
      return [];
    }
  }

  /// ─── Fungsi: Mengambil Semua Data Cabang (Grid Bawah "Untuk Anda") ───
  /// Memuat murni data tabel cabang yang sudah difilter status_approval='aktif' & status_toko=true
  /// Serta sudah menyertakan rating asli dari transaksi
  Future<List<Map<String, dynamic>>> getNearbyBranches({String? filter, String? searchQuery}) async {
    try {
      final headers = _authHeaders();
      if (headers == null) return [];

      String urlString = "$gatewayUrl/cabang";
      // Filter parameter dikirim ke backend untuk sorting
      if (filter != null && filter.isNotEmpty) {
        urlString = "$urlString?filter=${filter.toLowerCase()}";
      }

      if (searchQuery != null && searchQuery.isNotEmpty) {
        final separator = urlString.contains('?') ? '&' : '?';
        urlString = "$urlString${separator}search=$searchQuery";
      }

      final response = await http.get(Uri.parse(urlString), headers: headers);

      if (response.statusCode == 200) {
        final List<dynamic> rawData = json.decode(response.body);
        return rawData.map((item) {
          final Map<String, dynamic> branchItem = Map<String, dynamic>.from(item);
          // Rating asli dari API (bisa null jika belum ada review)
          if (branchItem['rating'] == null) {
            branchItem['rating'] = null;
          }
          branchItem['is_cabang_only'] = true;
          return branchItem;
        }).toList();
      }
      return [];
    } catch (e) {
      print("DEBUG EXCEPTION Branches: $e");
      return [];
    }
  }

  /// ─── Fungsi: Detail Cabang ───
  /// Digunakan oleh grid item bawah "Untuk Anda" untuk membuka info spesifik cabang (contoh: HP Service Center Semarang)
  Future<Map<String, dynamic>?> getCabangById(String cabangId) async {
    try {
      final headers = _authHeaders();
      if (headers == null) return null;

      final response = await http.get(Uri.parse("$gatewayUrl/cabang/$cabangId"), headers: headers);
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// ─── Fungsi: Status Buka/Tutup untuk semua cabang ───
  Future<Map<String, dynamic>> getBranchStatusMap() async {
    final headers = _authHeaders();
    if (headers == null) return {};

    try {
      final response = await http.get(
        Uri.parse("$gatewayUrl/jam_operasional/status"),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final Map<String, dynamic> statusMap = {};
        for (var item in data) {
          statusMap[item['id_cabang']] = item;
        }
        return statusMap;
      }
    } catch (e) {
      print("DEBUG STATUS ERROR: $e");
    }
    return {};
  }

  /// ─── Fungsi: User Profile ───
  Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      return await _authService.getUserProfile();
    } catch (e) {
      return null;
    }
  }
}