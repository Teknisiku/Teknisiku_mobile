import 'package:flutter/material.dart';
import 'package:teknisiku/service/auth_service.dart';
import '../../service/konfigurasi_pengguna_service.dart';

class KonfigurasiPenggunaPage extends StatefulWidget {
  const KonfigurasiPenggunaPage({super.key});

  @override
  State<KonfigurasiPenggunaPage> createState() => _KonfigurasiPenggunaPageState();
}

class _KonfigurasiPenggunaPageState extends State<KonfigurasiPenggunaPage> {
  final KonfigurasiPenggunaService _service = KonfigurasiPenggunaService();
  
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  
  bool _isLoading = true; 
  bool _isSaving = false; 

  static const Color _bgColor = Color(0xFF020C1B);
  static const Color _inputBgColor = Color(0xFF0A192F); 
  static const Color _accentBlue = Color(0xFF2D7CFF);

  @override
  void initState() {
    super.initState();
    // Tarik nama langsung dari memori Auth agar instan
    _namaController.text = AuthService.currentUserProfile?['nama'] ?? '';
    _fetchDataUser(); 
  }

  Future<void> _fetchDataUser() async {
    final userData = await _service.getProfilAktif();
    if (mounted) {
      setState(() {
        if (userData != null && userData['nama'] != null && userData['nama'].toString().isNotEmpty) {
          _namaController.text = userData['nama'].toString();
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _simpanData() async {
    // Validasi Password Baru
    if (_passwordController.text.isEmpty) {
      _showSnackBar('Password tidak boleh kosong!', Colors.redAccent);
      return;
    }
    
    if (_passwordController.text.length < 6) {
      _showSnackBar('Password minimal 6 karakter!', Colors.redAccent);
      return;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      _showSnackBar('Password dan Konfirmasi Password tidak cocok!', Colors.redAccent);
      return;
    }

    setState(() => _isSaving = true);

    // Langsung tembak API Change Password
    bool isSuccess = await _service.changePassword(_passwordController.text);

    if (mounted) {
      setState(() => _isSaving = false);
      if (isSuccess) {
        _showSnackBar('Password berhasil diubah!', Colors.green);
        // Hapus inputan setelah berhasil
        _passwordController.clear();
        _confirmPasswordController.clear();
        Navigator.pop(context, true); 
      } else {
        _showSnackBar('Gagal mengubah password. Coba lagi.', Colors.redAccent);
      }
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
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
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Konfigurasi Akun',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: _accentBlue))
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLabel('Nama Panggilan'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _namaController,
                  icon: Icons.person_outline,
                  hintText: 'Memuat nama...',
                  readOnly: true, // 🔒 NAMA DIKUNCI (Hanya get dari database)
                ),
                
                const SizedBox(height: 24),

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
                    // Tombol Mata Biru untuk Password
                    GestureDetector(
                      onTap: () => setState(() => _obscurePassword = !_obscurePassword),
                      child: Container(
                        height: 52, 
                        width: 52,
                        decoration: BoxDecoration(
                          color: _accentBlue,
                          borderRadius: BorderRadius.circular(16),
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
                
                const SizedBox(height: 24),

                _buildLabel('Konfirmasi password'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        controller: _confirmPasswordController,
                        icon: Icons.lock_outline,
                        hintText: '********',
                        isPassword: true,
                        obscureText: _obscureConfirmPassword,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Tombol Mata Biru untuk Konfirmasi Password
                    GestureDetector(
                      onTap: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                      child: Container(
                        height: 52, 
                        width: 52,
                        decoration: BoxDecoration(
                          color: _accentBlue,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          _obscureConfirmPassword ? Icons.visibility : Icons.visibility_off,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 40),

                // TOMBOL SIMPAN
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _simpanData,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accentBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      disabledBackgroundColor: _accentBlue.withOpacity(0.5),
                    ),
                    child: _isSaving 
                      ? const SizedBox(
                          height: 20, width: 20, 
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                        )
                      : const Text(
                          'Simpan',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required IconData icon,
    required String hintText,
    bool readOnly = false,
    bool isPassword = false,
    bool obscureText = false,
  }) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      obscureText: isPassword ? obscureText : false,
      style: TextStyle(color: readOnly ? Colors.white54 : Colors.white, fontSize: 14),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
        prefixIcon: Icon(icon, color: Colors.grey, size: 20),
        filled: true,
        fillColor: _inputBgColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}