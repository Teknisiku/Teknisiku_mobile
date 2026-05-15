import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:teknisiku/pages/auth/login.dart'; // Import dari folder baru
import 'package:teknisiku/pages/user/dashboard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://sscqrvgfszvahkexzfeh.supabase.co',
    anonKey: 'sb_publishable_GDfV81ebM5MYhwLMEWdYUQ_GjPXj16R',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Cek sesi user saat ini
    final session = Supabase.instance.client.auth.currentSession;

    return MaterialApp(
      title: 'Teknisiku',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF020C1B), // Deep Blue dari tema kita
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF8C00), // Orange aksen
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      // Jika session ada, langsung ke Dashboard, jika tidak ke Login
      home: session != null ? const DashboardPage() : const LoginPage(),
    );
  }
}