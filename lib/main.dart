import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:teknisiku/pages/splash_screen.dart';
import 'package:teknisiku/pages/auth/login.dart';
import 'package:teknisiku/pages/auth/costumize_profile.dart'; // Import this
import 'package:teknisiku/pages/mainscreen.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/push_notification_service.dart';

// Custom HttpOverrides to bypass bad certificate verification issues (e.g. self-signed local storage certs)
class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) => true;
  }
}

// Tambahkan observer global di sini
final RouteObserver<ModalRoute<void>> routeObserver = RouteObserver<ModalRoute<void>>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = MyHttpOverrides();

  // 0. Muat variabel lingkungan
  await dotenv.load(fileName: ".env");

  // 1. Inisialisasi Firebase (Pastikan google-services.json sudah ada untuk Android)
  try {
    final apiKey = dotenv.env['FIREBASE_API_KEY'];
    final appId = dotenv.env['FIREBASE_APP_ID'];
    
    if (apiKey != null && apiKey.isNotEmpty && appId != null && appId.isNotEmpty) {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: FirebaseOptions(
            apiKey: apiKey,
            appId: appId,
            messagingSenderId: "508920383588",
            projectId: "teknisiku-db8d8",
            storageBucket: "teknisiku-db8d8.firebasestorage.app",
          ),
        );
      }
      await PushNotificationService.initialize();
    } else {
      print("Firebase tidak diinisialisasi karena FIREBASE_API_KEY atau FIREBASE_APP_ID kosong di .env");
    }
  } catch (e) {
    print("Firebase initialization error: $e");
    print("Pastikan anda sudah setup Firebase di Firebase Console dan menambahkan google-services.json");
  }

  // 2. Inisialisasi Supabase
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] ?? '',
    anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? '',
  );

  // 2. Muat sesi dari SharedPreferences (Persistent Login)
  final authService = AuthService();
  await authService.loadSession();

  // 3. Update FCM Token jika user sudah login
  if (AuthService.accessToken != null) {
    PushNotificationService.updateToken();
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Cek status login dan kelengkapan profil
    final profile = AuthService.currentUserProfile;
    final bool isLoggedIn = profile != null;
    final bool isNewUser = profile?['is_new_user'] == true;

    return MaterialApp(
      title: 'Teknisiku',
      debugShowCheckedModeBanner: false,
      navigatorObservers: [routeObserver], // Tambahkan ini agar sistem bisa memantau perpindahan halaman
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF020C1B),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF8C00),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      // Gunakan status login dan isNewUser untuk menentukan halaman awal
       home: const SplashScreen(),

      routes: {
        '/login': (context) => const LoginPage(),
        '/dashboard': (context) => const MainScreen(),
        '/customize-profile': (context) => const CustomizeProfilePage(),
      },
    );
  }
}

