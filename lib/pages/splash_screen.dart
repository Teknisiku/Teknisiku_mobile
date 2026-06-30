import 'package:flutter/material.dart';
import 'package:teknisiku/service/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToNext();
  }

  void _navigateToNext() async {
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    final profile = AuthService.currentUserProfile;
    final bool isLoggedIn = profile != null;
    final bool isNewUser = profile?['is_new_user'] == true;

    if (isLoggedIn) {
      if (isNewUser) {
        Navigator.pushReplacementNamed(context, '/customize-profile');
      } else {
        Navigator.pushReplacementNamed(context, '/dashboard');
      }
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: Stack(
        children: [
          // Subtle radial gradient overlay
          Positioned.fill(
            child: CustomPaint(
              painter: _RadialGlowPainter(),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // --- Logo ---
                Container(
                  width: 150, // Kamu bisa sesuaikan ukurannya jika perlu
                  height: 150,
                  child: Image.asset(
                    'assets/logo1.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 32),
                  
                // --- Tagline ---
                const Text(
                  'Solusi Service & Perbaikan',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white38,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 48),
                // --- Loading indicator ---
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF8C00)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RadialGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFF8C00).withValues(alpha: 0.06),
          const Color(0xFF020C1B).withValues(alpha: 0.0),
        ],
        radius: 0.6,
        center: const Alignment(0.0, -0.3),
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
