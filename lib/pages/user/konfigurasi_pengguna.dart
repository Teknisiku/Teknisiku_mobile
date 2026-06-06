import 'package:flutter/material.dart';
import '../../service/konfigurasi_pengguna_service.dart';

class KonfigurasiPenggunaPage extends StatefulWidget {
  const KonfigurasiPenggunaPage({super.key});

  @override
  State<KonfigurasiPenggunaPage> createState() => _KonfigurasiPenggunaPageState();
}

class _KonfigurasiPenggunaPageState extends State<KonfigurasiPenggunaPage> {
  final KonfigurasiPenggunaService _service = KonfigurasiPenggunaService();
  
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _noTelpController = TextEditingController();
  final TextEditingController _oldPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _obscureOldPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  
  bool _isLoading = true; 
  bool _isSaving = false; 

  // Warna sesuai tema Dark Mode
  static const Color _bgColor = Color(0xFF020C1B);
  static const Color _inputBgColor = Color(0xFF0A192F); 
  static const Color _accentBlue = Color(0xFF2D7CFF);

  @override
  void initState() {
    super.initState();
    _fetchDataUser(); 
  }

  // Tarik data nama dan nomor telepon saat halaman dibuka
  Future<void> _fetchDataUser() async {
    final userData = await _service.getProfilAktif();
    if (userData != null && mounted) {
      setState(() {
        _namaController.text = userData['nama']?.toString() ?? '';
        _noTelpController.text = userData['no_telp']?.toString() ?? '';
        _isLoading = false;
      });
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _simpanData() async {
    // Validasi form password
    if (_newPasswordController.text.isNotEmpty) {
      if (_oldPasswordController.text.isEmpty) {
        _showSnackBar('Masukkan password lama terlebih dahulu!', Colors.redAccent);
        return;
      }
      if (_newPasswordController.text != _confirmPasswordController.text) {
        _showSnackBar('Password baru dan konfirmasi tidak cocok!', Colors.redAccent);
        return;
      }
    }

    setState(() => _isSaving = true);

    bool isSuccess = await _service.updateProfil(
      noTelp: _noTelpController.text.trim(),
      oldPassword: _oldPasswordController.text,
      newPassword: _newPasswordController.text,
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (isSuccess) {
        _showSnackBar('Konfigurasi akun berhasil disimpan!', Colors.green);
        Navigator.pop(context);
      } else {
        _showSnackBar('Gagal menyimpan data ke server. Coba lagi.', Colors.redAccent);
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
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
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
                  readOnly: true, // Tidak bisa diedit
                ),
                const SizedBox(height: 16),

                _buildLabel('Nomor Telepon'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _noTelpController,
                  icon: Icons.phone_outlined,
                  hintText: 'Contoh: 081234567890',
                  keyboardType: TextInputType.phone,
                ),
                
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Divider(color: Colors.white24, thickness: 1),
                ),

                _buildLabel('Password Lama (Kosongkan jika tidak diganti)'),
                const SizedBox(height: 8),
                _buildPasswordField(
                  controller: _oldPasswordController,
                  obscureText: _obscureOldPassword,
                  onToggle: () => setState(() => _obscureOldPassword = !_obscureOldPassword),
                ),
                const SizedBox(height: 16),

                _buildLabel('Password Baru'),
                const SizedBox(height: 8),
                _buildPasswordField(
                  controller: _newPasswordController,
                  obscureText: _obscureNewPassword,
                  onToggle: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
                ),
                const SizedBox(height: 16),

                _buildLabel('Konfirmasi Password Baru'),
                const SizedBox(height: 8),
                _buildPasswordField(
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPassword,
                  onToggle: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                ),
                
                const SizedBox(height: 40),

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
                const SizedBox(height: 40),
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
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
  }) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: keyboardType,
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

  Widget _buildPasswordField({
    required TextEditingController controller,
    required bool obscureText,
    required VoidCallback onToggle,
  }) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            obscureText: obscureText,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: '********',
              hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
              prefixIcon: const Icon(Icons.lock_outline, color: Colors.grey, size: 20),
              filled: true,
              fillColor: _inputBgColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: onToggle,
          child: Container(
            height: 52, 
            width: 52,
            decoration: BoxDecoration(
              color: _accentBlue,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              obscureText ? Icons.visibility : Icons.visibility_off,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }
}