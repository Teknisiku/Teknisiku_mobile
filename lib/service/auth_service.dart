import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'push_notification_service.dart';

class AuthService {
  // Pattern Singleton supaya instance-nya cuma satu di seluruh aplikasi
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final supabase = Supabase.instance.client;
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";

  // Data ini akan awet selama aplikasi tidak di-restart total
  static Map<String, dynamic>? currentUserProfile;
  static String? _accessToken;

  static String? get accessToken => _accessToken;

  Future<String?> signInWithGoogle() async {
    try {
      // 1. Inisialisasi Google Sign In
      // serverClientId (Wajib tipe WEB) diperlukan agar Supabase bisa memverifikasi token
      final GoogleSignIn googleSignIn = GoogleSignIn(
        serverClientId: dotenv.env['GOOGLE_SERVER_CLIENT_ID'],
      );

      // Force account selection by signing out first
      if (await googleSignIn.isSignedIn()) {
        await googleSignIn.signOut();
      }

      // Trigger flow login google
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        debugPrint("DEBUG: User membatalkan login Google (googleUser is null).");
        return null;
      }

      debugPrint("DEBUG: Google User ditemukan: ${googleUser.email}");

      // Ambil detail autentikasi dari google
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final accessToken = googleAuth.accessToken;
      final idToken = googleAuth.idToken;

      debugPrint("DEBUG: accessToken: ${accessToken != null ? 'TERSEDIA' : 'NULL'}");
      debugPrint("DEBUG: idToken: ${idToken != null ? 'TERSEDIA' : 'NULL'}");

      if (accessToken == null || idToken == null) {
        debugPrint("DEBUG: Gagal mendapatkan token dari Google (Token Null).");
        return null;
      }

      debugPrint("DEBUG: Mencoba login ke Supabase...");

      // 2. Login ke Supabase menggunakan ID Token dari Google
      final AuthResponse response = await supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );

      final session = response.session;
      final user = response.user;

      if (session == null || user == null) {
        debugPrint("DEBUG: Sesi Supabase tidak terbentuk (session/user null).");
        return null;
      }

      debugPrint("DEBUG: Login Supabase Berhasil. User ID: ${user.id}");
      _accessToken = session.accessToken;

      debugPrint("DEBUG: Mencoba mengambil profil dari Gateway...");

      // 3. Cek profil di Gateway (Tabel 'pengguna' di Database)
      final profile = await _fetchProfileFromGateway(_accessToken!);

      // Jika profil belum ada di database 'pengguna', maka user dianggap baru
      if (profile == null) {
        debugPrint("DEBUG: User baru terdeteksi (belum ada di tabel pengguna).");

        // Set data minimal ke memori
        currentUserProfile = {
          'id_user': user.id,
          'email': user.email,
          'nama': googleUser.displayName ?? user.email?.split('@').first,
          'role': 'user',
          'gambar_profile': googleUser.photoUrl,
          'is_new_user': true, // Tandai sebagai user baru
        };

        // Simpan sesi sementara ke cache
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_profile', json.encode(currentUserProfile));
        await prefs.setString('access_token', _accessToken!);

        // Redirect ke halaman kostumisasi
        return '/customize-profile';
      }

      // User lama ditemukan
      currentUserProfile = {...profile, 'is_new_user': false};
      _accessToken = session.accessToken;

      // Simpan ke cache
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_profile', json.encode(currentUserProfile));
      await prefs.setString('access_token', _accessToken!);

      // Generate dan Update FCM Token setelah login
      await PushNotificationService.updateToken();

      debugPrint("DEBUG: Login Google berhasil untuk user lama: ${profile['nama']}");
      return '/dashboard';
    } catch (e) {
      debugPrint("DEBUG ERROR signInWithGoogle: $e");
      return null;
    }
  }

  // Fungsi untuk memuat data dari cache saat aplikasi pertama kali dibuka
  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final String? userJson = prefs.getString('user_profile');
    final String? token = prefs.getString('access_token');

    if (userJson != null && token != null && token != "null") {
      currentUserProfile = json.decode(userJson);
      _accessToken = token;

      debugPrint(
        "DEBUG: Sesi lama ditemukan untuk: ${currentUserProfile?['nama']}",
      );
    } else {
      _accessToken = null;
      currentUserProfile = null;
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse("$gatewayUrl/auth/login"),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print("DEBUG DATA DARI BACKEND: $data");
        final token = (data['token'] ?? data['access_token']).toString().replaceAll('"', '').trim();

        try {
          // Gunakan recoverSession atau setSession dengan object yang benar
          // Jika token dari backend kamu adalah JWT Supabase, cara ini harusnya berhasil:
          await supabase.auth.setSession(token);
          print("DEBUG: Session berhasil di-set ke Supabase");
        } catch (e) {
          print("DEBUG: Gagal setSession: $e");
        }

        // Simpan ke static memory
        currentUserProfile = {...data['user'], 'is_new_user': false};
        _accessToken = token;

        // SIMPAN KE CACHE (SharedPreferences)
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_profile', json.encode(currentUserProfile));
        await prefs.setString('access_token', _accessToken!);

        // Generate dan Update FCM Token setelah login
        await PushNotificationService.updateToken();

        print("Login Berhasil! Sesi disimpan ke cache.");
        return true;
      }
      return false;
    } catch (e) {
      print("Login Error: $e");
      return false;
    }
  }

  Future<String?> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await supabase.auth.signUp(
        email: email,
        password: password,
        data: {'nama': email.split('@').first, 'role': 'user'},
      );

      // Deteksi jika email sudah terdaftar (Supabase Email Enumeration Protection)
      if (response.user != null && response.user!.identities != null && response.user!.identities!.isEmpty) {
        return "Email sudah terdaftar. Silakan menuju halaman Login.";
      }

      debugPrint("DEBUG: OTP signup dikirim ke $email.");
      return null;
    } on AuthException catch (e) {
      debugPrint("DEBUG ERROR signUpWithEmail AuthException: ${e.message}");
      return e.message;
    } catch (e) {
      debugPrint("DEBUG ERROR signUpWithEmail: $e");
      return e.toString();
    }
  }

  Future<Map<String, dynamic>?> verifySignUpOtp({
    required String email,
    required String otp,
  }) async {
    try {
      final response = await supabase.auth.verifyOTP(
        type: OtpType.signup,
        email: email,
        token: otp,
      );

      final session = response.session;
      final user = response.user;

      if (session == null || user == null) {
        debugPrint("DEBUG: Verifikasi OTP tidak mengembalikan sesi.");
        return null;
      }

      _accessToken = session.accessToken;

      final profile = await _fetchProfileFromGateway(_accessToken!);
      currentUserProfile =
          profile != null
              ? {...profile, 'is_new_user': false}
              : {
                'id_user': user.id,
                'email': user.email ?? email,
                'nama': email.split('@').first,
                'role': 'user',
                'gambar_profile': null,
                'is_new_user': true,
              };

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_profile', json.encode(currentUserProfile));
      await prefs.setString('access_token', _accessToken!);

      debugPrint("DEBUG: Signup OTP berhasil dan sesi disimpan.");
      return currentUserProfile;
    } catch (e) {
      debugPrint("DEBUG ERROR verifySignUpOtp: $e");
      return null;
    }
  }

  Future<String?> resendSignUpOtp({
    required String email,
    required String password,
  }) async {
    return signUpWithEmail(email: email, password: password);
  }

  Future<Map<String, dynamic>?> _fetchProfileFromGateway(String token) async {
    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/user/profile"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        return Map<String, dynamic>.from(json.decode(response.body));
      }

      debugPrint(
        "DEBUG: Ambil profil signup gagal ${response.statusCode}: ${response.body}",
      );
    } catch (e) {
      debugPrint("DEBUG ERROR _fetchProfileFromGateway: $e");
    }

    return null;
  }

  Future<Map<String, dynamic>?> getUserProfile() async {
    return currentUserProfile;
  }

  Future<Map<String, dynamic>?> updateProfile({
    required String nama,
    Uint8List? imageBytes,
    String? ext,
    bool deleteExistingImage = false,
  }) async {
    if (_accessToken == null) {
      debugPrint("DEBUG: Update profil gagal karena token null.");
      return null;
    }

    try {
      final cleanToken = _accessToken!.replaceAll('"', '').trim();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse("$gatewayUrl/user/profile"),
      );

      request.headers['Authorization'] = 'Bearer $cleanToken';
      request.fields['nama'] = nama;

      if (imageBytes != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'gambar_profile',
            imageBytes,
            filename: 'profile_update.${ext ?? 'jpg'}',
          ),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        final updatedProfile = Map<String, dynamic>.from(decoded['data']);

        // Update profile and set is_new_user to false
        currentUserProfile = {
          ...?currentUserProfile,
          ...updatedProfile,
          'is_new_user': false,
        };

        if (deleteExistingImage && imageBytes == null) {
          final imageDeleted = await deleteProfileImage();
          if (!imageDeleted) return null;
        } else {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
            'user_profile',
            json.encode(currentUserProfile),
          );
        }

        debugPrint("DEBUG: Profil berhasil diperbarui.");
        return currentUserProfile;
      }

      debugPrint(
        "DEBUG: Update profil gagal ${response.statusCode}: ${response.body}",
      );
    } catch (e) {
      debugPrint("DEBUG ERROR updateProfile: $e");
    }

    return null;
  }

  Future<bool> deleteProfileImage() async {
    if (_accessToken == null) {
      debugPrint("DEBUG: Hapus foto profil gagal karena token null.");
      return false;
    }

    try {
      final cleanToken = _accessToken!.replaceAll('"', '').trim();
      final response = await http.delete(
        Uri.parse("$gatewayUrl/user/profile"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        currentUserProfile = {...?currentUserProfile, 'gambar_profile': null};

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_profile', json.encode(currentUserProfile));
        debugPrint("DEBUG: Foto profil berhasil dihapus.");
        return true;
      }

      debugPrint(
        "DEBUG: Hapus foto profil gagal ${response.statusCode}: ${response.body}",
      );
    } catch (e) {
      debugPrint("DEBUG ERROR deleteProfileImage: $e");
    }

    return false;
  }

  Future<List<dynamic>> getUserDevices() async {
    // Ambil ID dari profile, coba beberapa kemungkinan key
    final userId = currentUserProfile?['id_user'] ?? currentUserProfile?['id'];

    if (userId == null) {
      debugPrint("DEBUG: Tidak bisa mengambil perangkat karena userId null.");
      return [];
    }

    try {
      debugPrint(
        "DEBUG: Mengambil perangkat untuk userId: $userId dari Supabase...",
      );

      // Ambil dari tabel 'perangkat' di Supabase dengan filter userId
      final List<dynamic> response = await supabase
          .from('perangkat')
          .select("*")
          .eq('id_user', userId);

      debugPrint(
        "DEBUG: Ditemukan ${response.length} perangkat dari Supabase.",
      );

      // Jika kosong (mungkin RLS memblokir anon), coba fallback ke Gateway
      if (response.isEmpty) {
        return await _fetchDevicesFromGateway(userId);
      }

      return response;
    } catch (e) {
      debugPrint("DEBUG ERROR getUserDevices (Supabase): $e");
      return await _fetchDevicesFromGateway(userId);
    }
  }

  /// Helper untuk mengambil data perangkat dari API Gateway Express
  Future<List<dynamic>> _fetchDevicesFromGateway(dynamic userId) async {
    if (_accessToken == null) {
      debugPrint("DEBUG: Fallback Gateway gagal karena token null.");
      return [];
    }

    try {
      debugPrint("DEBUG: Mencoba fetch devices via API Gateway fallback...");
      final cleanToken = _accessToken!.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/perangkat/my"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $cleanToken',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        debugPrint(
          "DEBUG: Berhasil ambil ${data.length} perangkat via Gateway.",
        );
        return data;
      } else {
        debugPrint("DEBUG: Gateway balikkan status ${response.statusCode}");
      }
    } catch (err) {
      debugPrint("DEBUG ERROR _fetchDevicesFromGateway: $err");
    }
    return [];
  }

  static Future<void> logout() async {
    try {
      // 0. Hapus FCM Token di Backend (Express Gateway)
      if (_accessToken != null) {
        try {
          final cleanToken = _accessToken!.replaceAll('"', '').trim();
          final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";
          
          await http.post(
            Uri.parse("$gatewayUrl/notifikasi/delete-fcm"),
            headers: {'Authorization': 'Bearer $cleanToken'},
          ).timeout(const Duration(seconds: 3));
          
          debugPrint("DEBUG: FCM Token berhasil dihapus di backend.");
        } catch (fcmErr) {
          debugPrint("DEBUG: Gagal hapus FCM di backend (mungkin timeout): $fcmErr");
        }
      }

      // 1. Hapus dari cache
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('user_profile');
      await prefs.remove('access_token');

      // 2. Sign out dari Supabase
      await Supabase.instance.client.auth.signOut();

      // 3. Bersihkan memori
      _accessToken = null;
      currentUserProfile = null;

      debugPrint("DEBUG: Logout berhasil, cache dibersihkan.");
    } catch (e) {
      debugPrint("Logout Error: $e");
    }
  }
}
