import 'package:http/http.dart' as http;
import 'auth_service.dart';

class KonfigurasiPenggunaService {
  final String gatewayUrl = "http://172.16.160.191:3000/api";

  Future<bool> updateNama(String nama) async {
    try {
      final token = AuthService.accessToken;

      if (token == null) return false;

      var request = http.MultipartRequest(
        'POST',
        Uri.parse("$gatewayUrl/user/profile"),
      );

      request.headers['Authorization'] =
          'Bearer ${token.replaceAll('"', '').trim()}';

      request.fields['nama'] = nama;

      var response = await request.send();

      final responseBody =
          await response.stream.bytesToString();

      print("STATUS: ${response.statusCode}");
      print("BODY: $responseBody");

      return response.statusCode == 200;
    } catch (e) {
      print("ERROR: $e");
      return false;
    }
  }
}