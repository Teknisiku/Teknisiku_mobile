import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
  final TextEditingController _noTelpController = TextEditingController(); // Controller baru
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  
  bool _isLoading = true; 
  bool _isSaving = false; 

  bool get _isGoogleUser {
    final user = Supabase.instance.client.auth.currentUser;
    return user?.appMetadata['provider'] == 'google';
  }

  static const Color _bgColor = Color(0xFF020C1B);
  static const Color _inputBgColor = Color(0xFF0A192F); 
  static const Color _accentBlue = Color(0xFF2D7CFF);

  @override
  void initState() {
    super.initState();
    _namaController.text = AuthService.currentUserProfile?['nama'] ?? '';
    _noTelpController.text = AuthService.currentUserProfile?['no_telp']?.toString() ?? '';
    _fetchDataUser(); 
  }

  Future<void> _fetchDataUser() async {
    final userData = await _service.getProfilAktif();
    if (mounted) {
      setState(() {
        if (userData != null) {
          if (userData['nama'] != null) _namaController.text = userData['nama'].toString();
          _noTelpController.text = userData['no_telp']?.toString() ?? '';
          
          // Update global cache and local storage
          AuthService.currentUserProfile = {
            ...?AuthService.currentUserProfile,
            ...userData,
          };
          _service.saveProfileToLocal(AuthService.currentUserProfile!);
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _simpanData() async {
    final String newNoTelp = _noTelpController.text.trim();
    final String oldNoTelp = AuthService.currentUserProfile?['no_telp']?.toString() ?? '';
    
    bool hasTelpChange = newNoTelp != oldNoTelp;
    bool hasPasswordChange = _passwordController.text.isNotEmpty && !_isGoogleUser;

    if (!hasTelpChange && !hasPasswordChange) {
      _showSnackBar('Tidak ada perubahan yang dilakukan.', Colors.orange);
      return;
    }

    setState(() => _isSaving = true);

    bool telpSuccess = true;
    bool pwSuccess = true;

    // 1. Update Nomor Telepon jika ada perubahan
    if (hasTelpChange) {
      telpSuccess = await _service.updateProfil(
        noTelp: newNoTelp,
        nama: _namaController.text,
      );
    }

    // 2. Update Password jika diisi
    if (hasPasswordChange) {
      if (_passwordController.text.length < 6) {
        _showSnackBar('Password minimal 6 karakter!', Colors.redAccent);
        setState(() => _isSaving = false);
        return;
      }
      if (_passwordController.text != _confirmPasswordController.text) {
        _showSnackBar('Password dan Konfirmasi tidak cocok!', Colors.redAccent);
        setState(() => _isSaving = false);
        return;
      }
      pwSuccess = await _service.changePassword(_passwordController.text);
    }

    if (mounted) {
      setState(() => _isSaving = false);
      if (telpSuccess && pwSuccess) {
        _showSnackBar('Perubahan berhasil disimpan!', Colors.green);
        Navigator.pop(context, true); 
      } else {
        String errorMsg = "Gagal menyimpan perubahan";
        if (!telpSuccess && !pwSuccess) {
          errorMsg = "Gagal memperbarui profil dan password";
        } else if (!telpSuccess) {
          errorMsg = "Gagal memperbarui nomor telepon";
        } else if (!pwSuccess) {
          errorMsg = "Gagal memperbarui password";
        }
        _showSnackBar(errorMsg, Colors.redAccent);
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
    _noTelpController.dispose();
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
        title: const Text('Konfigurasi Akun', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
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
                _buildTextField(controller: _namaController, icon: Icons.person_outline, hintText: 'Memuat nama...', readOnly: true),
                
                const SizedBox(height: 24),

                _buildLabel('Nomor Telepon'),
                const SizedBox(height: 8),
                _buildTextField(controller: _noTelpController, icon: Icons.phone_outlined, hintText: 'Contoh: 081234567890', keyboardType: TextInputType.phone),
                
                const SizedBox(height: 24),


                if (_isGoogleUser)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A192F),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: Colors.orange, size: 20),
                        const SizedBox(width: 12),
                        const Flexible(
                          child: Text(
                            'Akun terdaftar dengan Google. Tidak dapat mengubah password.',
                            style: TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  const SizedBox(height: 24),

                  _buildLabel('Password Baru'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _buildTextField(controller: _passwordController, icon: Icons.lock_outline, hintText: '********', isPassword: true, obscureText: _obscurePassword)),
                      const SizedBox(width: 12),
                      _buildEyeButton(obscure: _obscurePassword, onToggle: () => setState(() => _obscurePassword = !_obscurePassword)),
                    ],
                  ),
                  
                  const SizedBox(height: 24),

                  _buildLabel('Konfirmasi password'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _buildTextField(controller: _confirmPasswordController, icon: Icons.lock_outline, hintText: '********', isPassword: true, obscureText: _obscureConfirmPassword)),
                      const SizedBox(width: 12),
                      _buildEyeButton(obscure: _obscureConfirmPassword, onToggle: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword)),
                    ],
                  ),
                ],
                
                const SizedBox(height: 40),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _simpanData,
                    style: ElevatedButton.styleFrom(backgroundColor: _accentBlue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    child: _isSaving 
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Simpan', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildLabel(String text) => Text(text, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500));

  Widget _buildEyeButton({required bool obscure, required VoidCallback onToggle}) => GestureDetector(
    onTap: onToggle,
    child: Container(
      height: 52, width: 52,
      decoration: BoxDecoration(color: _accentBlue, borderRadius: BorderRadius.circular(16)),
      child: Icon(obscure ? Icons.visibility : Icons.visibility_off, color: Colors.white, size: 20),
    ),
  );

  Widget _buildTextField({
    required TextEditingController controller,
    required IconData icon,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
    bool isPassword = false,
    bool obscureText = false,
  }) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: keyboardType,
      obscureText: isPassword ? obscureText : false,
      style: TextStyle(color: readOnly ? Colors.white54 : Colors.white, fontSize: 14),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
        prefixIcon: Icon(icon, color: Colors.grey, size: 20),
        filled: true,
        fillColor: _inputBgColor,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }
}