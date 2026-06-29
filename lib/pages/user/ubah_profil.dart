import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/utils/file_helper.dart';
class UbahProfilPage extends StatefulWidget {
  const UbahProfilPage({super.key});

  @override
  State<UbahProfilPage> createState() => _UbahProfilPageState();
}

class _UbahProfilPageState extends State<UbahProfilPage> {
  final AuthService _authService = AuthService();
  final TextEditingController _nameController = TextEditingController();

  Uint8List? _imageBytes;
  String? _imageExtension;
  String? _avatarUrl;
  bool _imageDeleted = false;
  bool _isSaving = false;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    final profile = AuthService.currentUserProfile ?? {};
    _nameController.text = profile['nama'] ?? '';
    _avatarUrl = profile['gambar_profile'];
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final pickedImage = await FileHelper.pickImageWithValidation(context, source);

    if (pickedImage == null) return;

    final bytes = await pickedImage.readAsBytes();
    setState(() {
      _imageBytes = bytes;
      _imageExtension = pickedImage.name.split('.').last;
      _imageDeleted = false;
      _avatarUrl = null;
    });
  }

  void _showImageOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0A192F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        final hasImage =
            _imageBytes != null ||
            (_avatarUrl != null && _avatarUrl!.isNotEmpty);

        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.white),
                title: const Text(
                  "Galeri",
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.white),
                title: const Text(
                  "Kamera",
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              if (hasImage)
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.redAccent),
                  title: const Text(
                    "Hapus Foto",
                    style: TextStyle(color: Colors.redAccent),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _imageBytes = null;
                      _imageExtension = null;
                      _avatarUrl = null;
                      _imageDeleted = true;
                    });
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveProfile() async {
    final nama = _nameController.text.trim();
    if (nama.isEmpty) {
      _showMessage("Nama panggilan wajib diisi.");
      return;
    }

    setState(() => _isSaving = true);

    final updatedProfile = await _authService.updateProfile(
      nama: nama,
      imageBytes: _imageBytes,
      ext: _imageExtension,
      deleteExistingImage: _imageDeleted,
    );

    if (!mounted) return;

    setState(() => _isSaving = false);

    if (updatedProfile == null) {
      _showMessage("Gagal menyimpan profil.");
      return;
    }

    _showMessage("Profil berhasil disimpan.");
    Navigator.pop(context, true);
  }

  Future<void> _logout() async {
    setState(() => _isLoggingOut = true);
    await AuthService.logout();

    if (!mounted) return;

    Navigator.of(
      context,
      rootNavigator: true,
    ).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF0A192F),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);
    const Color cardBg = Color(0xFF0A192F);
    const Color accentBlue = Color(0xFF1E6AFB);

    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leadingWidth: 48,
        leading: Padding(
          padding: const EdgeInsets.only(left: 14),
          child: Center(
            child: InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white70),
                ),
                child: const Icon(
                  Icons.chevron_left,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ),
        titleSpacing: 0,
        title: const Text(
          "Profil Saya",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 26),
        child: Column(
          children: [
            const SizedBox(height: 58),
            Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 112,
                    height: 112,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: cardBg,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _buildAvatar(),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 2,
                    child: InkWell(
                      onTap: _showImageOptions,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: const BoxDecoration(
                          color: accentBlue,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.edit,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 82),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Nama Panggilan",
                style: TextStyle(color: Colors.white70, fontSize: 10),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                filled: true,
                fillColor: cardBg,
                prefixIcon: const Icon(
                  Icons.person,
                  color: Colors.white38,
                  size: 18,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.white10),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: accentBlue),
                ),
              ),
            ),
            const SizedBox(height: 80),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentBlue,
                  disabledBackgroundColor: accentBlue.withValues(alpha: 0.5),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        "Simpan",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 72),
            // TextButton(
            //   onPressed: _isLoggingOut ? null : _logout,
            //   child: const Text(
            //     "Log Out",
            //     style: TextStyle(
            //       color: Colors.red,
            //       fontWeight: FontWeight.bold,
            //       decoration: TextDecoration.underline,
            //       decorationColor: Colors.red,
            //       fontSize: 12,
            //     ),
            //   ),
            // ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    if (_imageBytes != null) {
      return Image.memory(_imageBytes!, fit: BoxFit.cover);
    }

    if (_avatarUrl != null && _avatarUrl!.isNotEmpty) {
      return Image.network(
        _avatarUrl!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return const Icon(Icons.person, color: Colors.white54, size: 52);
        },
      );
    }

    return const Icon(Icons.person, color: Colors.white54, size: 52);
  }
}
