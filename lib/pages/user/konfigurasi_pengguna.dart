import 'package:flutter/material.dart';
import '../../service/konfigurasi_pengguna_service.dart';

class KonfigurasiPenggunaPage extends StatefulWidget {
  const KonfigurasiPenggunaPage({super.key});

  @override
  State<KonfigurasiPenggunaPage> createState() => _KonfigurasiPenggunaPageState();
}

class _KonfigurasiPenggunaPageState extends State<KonfigurasiPenggunaPage> {
  final KonfigurasiPenggunaService _service = KonfigurasiPenggunaService();
  
  // Controller untuk membaca inputan
  final TextEditingController _namaController = TextEditingController(text: 'Ray Egan Primodium');
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  // State
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  // ─── WARNA (Sesuai tema aplikasi) ──────────────────────────────────────────
  static const Color _bgColor = Color(0xFF0F1923);
  static const Color _inputBgColor = Color(0xFF1A2535); 
  static const Color _accentBlue = Color(0xFF2196F3);
  static const Color _textPrimary = Colors.white;

  void _simpanKonfigurasi() async {
    // Validasi sederhana
    if (_passwordController.text.isNotEmpty && 
        _passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password dan Konfirmasi Password tidak cocok!'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    // Hit service
    bool isSuccess = await _service.updateProfil(
      namaPanggilan: _namaController.text,
      password: _passwordController.text,
    );

    setState(() => _isLoading = false);

    if (isSuccess && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Konfigurasi akun berhasil disimpan!'),
          backgroundColor: Colors.green,
        ),
      );
      // Kembali ke halaman sebelumnya setelah berhasil
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── NAMA PANGGILAN ───
            _buildLabel('Nama Panggilan'),
            const SizedBox(height: 8),
            _buildTextField(
              controller: _namaController,
              icon: Icons.person_outline,
              hintText: 'Nama panggilan kamu',
            ),
            const SizedBox(height: 20),

            // ─── PASSWORD ───
            _buildLabel('Password'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    controller: _passwordController,
                    icon: Icons.lock_outline,
                    hintText: '********',
                    isPassword: true,
                    obscureText: _obscurePassword,
                  ),
                ),
                const SizedBox(width: 12),
                // Tombol Mata (Eye Icon) disamping password
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                  child: Container(
                    height: 52, 
                    width: 52,
                    decoration: BoxDecoration(
                      color: _accentBlue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _obscurePassword ? Icons.visibility : Icons.visibility_off,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ─── KONFIRMASI PASSWORD ───
            _buildLabel('Konfirmasi password'),
            const SizedBox(height: 8),
            _buildTextField(
              controller: _confirmPasswordController,
              icon: Icons.lock_outline,
              hintText: '********',
              isPassword: true,
              obscureText: _obscureConfirmPassword,
              // Jika ingin ada tombol mata juga di konfirmasi password, ubah lewat properti suffixIcon di fungsi _buildTextField
            ),
            
            const SizedBox(height: 40),

            // ─── TOMBOL SIMPAN ───
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _simpanKonfigurasi,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accentBlue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                  disabledBackgroundColor: _accentBlue.withOpacity(0.5),
                ),
                child: _isLoading 
                  ? const SizedBox(
                      height: 20, 
                      width: 20, 
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                    )
                  : const Text(
                      'Simpan',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── WIDGET BUILDERS ──────────────────────────────────────────────────────

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _bgColor,
      elevation: 0,
      leadingWidth: 64,
      leading: Padding(
        padding: const EdgeInsets.only(left: 20.0),
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white54, width: 1.2),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new, 
              color: Colors.white, 
              size: 16,
            ),
          ),
        ),
      ),
      title: const Text(
        'Konfigurasi Akun',
        style: TextStyle(
          color: _textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: _textPrimary,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required IconData icon,
    required String hintText,
    bool isPassword = false,
    bool obscureText = false,
  }) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: _inputBgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        style: const TextStyle(color: _textPrimary, fontSize: 14),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(color: Colors.white54, fontSize: 14),
          prefixIcon: Icon(icon, color: Colors.white54, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }
}