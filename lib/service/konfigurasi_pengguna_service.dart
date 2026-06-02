import 'package:http/http.dart' as http;
// import 'auth_service.dart'; // Uncomment jika butuh token nanti

class KonfigurasiPenggunaService {
  static final KonfigurasiPenggunaService _instance = KonfigurasiPenggunaService._internal();
  factory KonfigurasiPenggunaService() => _instance;
  KonfigurasiPenggunaService._internal();

  final String gatewayUrl = "http://192.168.18.175:3000/api";

  /// Fungsi untuk menyimpan update profil dan password ke API
  Future<bool> updateProfil({
    required String namaPanggilan,
    required String password,
  }) async {
    try {
      // TODO: Implementasi hit HTTP PUT/POST ke endpoint update profil
      // Contoh:
      // final token = AuthService.accessToken;
      // final response = await http.put(
      //   Uri.parse("$gatewayUrl/users/update"),
      //   headers: {'Authorization': 'Bearer $token'},
      //   body: {'nama': namaPanggilan, 'password': password},
      // );
      
      // Simulasi loading selama 1 detik
      await Future.delayed(const Duration(seconds: 1));
      
      print("DEBUG SUCCESS: Konfigurasi berhasil diupdate untuk $namaPanggilan");
      return true; // Anggap sukses
    } catch (e) {
      print("DEBUG EXCEPTION updateProfil: $e");
      return false;
    }
  }
}