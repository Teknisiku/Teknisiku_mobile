import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:teknisiku/pages/auth/login.dart';
import 'package:teknisiku/pages/mainscreen.dart';
import 'package:teknisiku/service/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Inisialisasi Supabase
  await Supabase.initialize(
    url: 'https://sscqrvgfszvahkexzfeh.supabase.co',
    anonKey: 'sb_publishable_GDfV81ebM5MYhwLMEWdYUQ_GjPXj16R',
  );

  // 2. Muat sesi dari SharedPreferences (Persistent Login)
  final authService = AuthService();
  await authService.loadSession();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Cek apakah data user ada di AuthService setelah loadSession
    final bool isLoggedIn = AuthService.currentUserProfile != null;

    return MaterialApp(
      title: 'Teknisiku',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF020C1B),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF8C00),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      // Gunakan status login untuk menentukan halaman awal
      home: isLoggedIn ? const MainScreen() : const LoginPage(),
      routes: {
        '/login': (context) => const LoginPage(),
        '/dashboard': (context) => const MainScreen(),
      },
    );
  }
}
