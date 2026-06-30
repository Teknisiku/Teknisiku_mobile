import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:teknisiku/service/ajuan_service.dart';
import 'package:teknisiku/service/notification_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AjuanTeknisiPage extends StatefulWidget {
  const AjuanTeknisiPage({super.key});

  @override
  State<AjuanTeknisiPage> createState() => _AjuanTeknisiPageState();
}

class _AjuanTeknisiPageState extends State<AjuanTeknisiPage> {
  final TextEditingController _deskripsiController = TextEditingController();
  final AjuanService _ajuanService = AjuanService();

  String? _selectedBranchId;
  String? _selectedBranchName;
  String? _selectedBranchOwnerId;
  bool _isSubmitting = false;

  Uint8List? _ijazahBytes;
  String? _ijazahName;
  Uint8List? _sertifikatBytes;
  String? _sertifikatName;
  Uint8List? _ktpBytes;
  String? _ktpName;

  @override
  void dispose() {
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _pickFile(String type) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true,
      );

      if (result != null) {
        final platformFile = result.files.single;
        Uint8List? bytes;
        String? name = platformFile.name;

        if (platformFile.bytes != null) {
          bytes = platformFile.bytes;
        } else if (platformFile.path != null) {
          bytes = await File(platformFile.path!).readAsBytes();
        }

        if (bytes != null) {
          setState(() {
            if (type == 'ijazah') {
              _ijazahBytes = bytes;
              _ijazahName = name;
            } else if (type == 'sertifikat') {
              _sertifikatBytes = bytes;
              _sertifikatName = name;
            } else if (type == 'ktp') {
              _ktpBytes = bytes;
              _ktpName = name;
            }
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal memilih file: $e")),
        );
      }
    }
  }

  void _showBranchPicker() async {
    final branches = await _ajuanService.getAllCabang();
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0A192F),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return _BranchPickerModal(
          branches: branches,
          onSelected: (id, name, ownerId) {
            setState(() {
              _selectedBranchId = id;
              _selectedBranchName = name;
              _selectedBranchOwnerId = ownerId;
            });
          },
        );
      },
    );
  }

  Future<void> _submit() async {
    if (_selectedBranchId == null || _deskripsiController.text.isEmpty || _ijazahBytes == null || _ktpBytes == null || _sertifikatBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Mohon lengkapi semua data dan dokumen!"), backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final success = await _ajuanService.applyTeknisi(
      idCabang: _selectedBranchId!,
      deskripsi: _deskripsiController.text,
      ijazahBytes: _ijazahBytes!,
      ijazahName: _ijazahName!,
      ktpBytes: _ktpBytes!,
      ktpName: _ktpName!,
      sertifikatBytes: _sertifikatBytes!,
      sertifikatName: _sertifikatName!,
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (success) {
        if (_selectedBranchOwnerId != null && _selectedBranchOwnerId!.isNotEmpty) {
          // Attempt to get the newly created id_teknisi
          String? relationId = _selectedBranchId;
          try {
            final userId = Supabase.instance.client.auth.currentUser?.id;
            if (userId != null) {
              final latestTeknisi = await Supabase.instance.client
                  .from('teknisi')
                  .select('id_teknisi')
                  .eq('id_user', userId)
                  .order('created_at', ascending: false)
                  .limit(1)
                  .maybeSingle();
              if (latestTeknisi != null && latestTeknisi['id_teknisi'] != null) {
                relationId = latestTeknisi['id_teknisi'].toString();
              }
            }
          } catch (e) {
            debugPrint("Error fetching latest id_teknisi: $e");
          }

          // Send notification to branch owner
          NotificationService().sendNotification(
            idUser: _selectedBranchOwnerId!,
            title: "Ada Pelamar Teknisi Baru",
            body: "Seorang teknisi baru telah melamar ke cabang Anda (${_selectedBranchName ?? 'Cabang'}). Silakan periksa berkas lamaran.",
            type: "pendaftaran_teknisi",
            relationId: relationId,
          );
        }

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Pengajuan teknisi berhasil dikirim!"), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Gagal mengirim pengajuan. Silakan coba lagi."), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);
    const Color secondaryBg = Color(0xFF0A192F);
    const Color accentBlue = Color(0xFF1E6AFB);
    const Color accentOrange = Color(0xFFFF8C00);

    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Ajukan Mitra Teknisi", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.chevron_left, color: Colors.white), onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Registrasi Teknisi", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text("Daftarkan diri Anda sebagai tenaga ahli pada cabang mitra kami.", style: TextStyle(color: Colors.white60, fontSize: 14)),
            const SizedBox(height: 32),

            // Pilih Cabang
            _buildSelectInput(
              label: "Pilih Cabang Tujuan",
              value: _selectedBranchName ?? "Klik untuk memilih cabang",
              onTap: _showBranchPicker,
              icon: Icons.store_rounded,
            ),

            // Deskripsi
            _buildTextInput(
              label: "Deskripsi Pengalaman & Keahlian",
              hint: "Jelaskan spesialisasi Anda (misal: Service HP Android/iOS, Perbaikan Laptop, dll)...",
              controller: _deskripsiController,
              maxLines: 4,
            ),

            const Padding(
              padding: EdgeInsets.only(bottom: 16, top: 8),
              child: Row(
                children: [
                  Icon(Icons.drive_folder_upload_rounded, color: accentOrange, size: 18),
                  SizedBox(width: 8),
                  Text("Dokumen Pendukung", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                ],
              ),
            ),

            _buildUploadCard(label: "Ijazah Terakhir", hint: "Format PDF/Gambar", fileName: _ijazahName, icon: Icons.school_rounded, onTap: () => _pickFile('ijazah')),
            _buildUploadCard(label: "Sertifikat Keahlian", hint: "Format PDF/Gambar", fileName: _sertifikatName, icon: Icons.verified_user_rounded, onTap: () => _pickFile('sertifikat')),
            _buildUploadCard(label: "Kartu Tanda Penduduk (KTP)", hint: "Format PDF/Gambar", fileName: _ktpName, icon: Icons.credit_card_rounded, onTap: () => _pickFile('ktp')),

            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(backgroundColor: accentBlue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: _isSubmitting 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text("Kirim Pengajuan Teknisi", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectInput({required String label, required String value, required VoidCallback onTap, required IconData icon}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFF0A192F), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
              child: Row(
                children: [
                  Icon(icon, color: const Color(0xFF1E6AFB), size: 20),
                  const SizedBox(width: 12),
                  Expanded(child: Text(value, style: TextStyle(color: value.contains("Klik") ? Colors.white24 : Colors.white, fontSize: 14))),
                  const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextInput({required String label, required String hint, required TextEditingController controller, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            maxLines: maxLines,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
              filled: true,
              fillColor: const Color(0xFF0A192F),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white10)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white10)),
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadCard({required String label, required String hint, required String? fileName, required IconData icon, required VoidCallback onTap}) {
    final bool isFileUploaded = fileName != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFF0A192F), borderRadius: BorderRadius.circular(12), border: Border.all(color: isFileUploaded ? const Color(0xFFFF8C00).withOpacity(0.4) : Colors.white10)),
              child: Row(
                children: [
                  Icon(isFileUploaded ? Icons.check_circle : icon, color: isFileUploaded ? const Color(0xFFFF8C00) : const Color(0xFF1E6AFB)),
                  const SizedBox(width: 16),
                  Expanded(child: Text(fileName ?? hint, style: TextStyle(color: isFileUploaded ? Colors.white : Colors.white54, fontSize: 14))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BranchPickerModal extends StatefulWidget {
  final List<dynamic> branches;
  final Function(String, String, String) onSelected;
  const _BranchPickerModal({required this.branches, required this.onSelected});

  @override
  State<_BranchPickerModal> createState() => _BranchPickerModalState();
}

class _BranchPickerModalState extends State<_BranchPickerModal> {
  late List<dynamic> _filteredBranches;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredBranches = widget.branches;
  }

  void _filter(String query) {
    setState(() {
      _filteredBranches = widget.branches.where((b) => b['nama_cabang'].toString().toLowerCase().contains(query.toLowerCase())).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      height: MediaQuery.of(context).size.height * 0.8,
      child: Column(
        children: [
          const Text("Pilih Cabang Tujuan", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 20),
          TextField(
            controller: _searchController,
            onChanged: _filter,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: "Cari nama cabang...",
              hintStyle: const TextStyle(color: Colors.white24),
              prefixIcon: const Icon(Icons.search, color: Colors.white24),
              filled: true,
              fillColor: Colors.white.withOpacity(0.05),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: _filteredBranches.isEmpty
              ? const Center(child: Text("Cabang tidak ditemukan", style: TextStyle(color: Colors.white24)))
              : ListView.builder(
                  itemCount: _filteredBranches.length,
                  itemBuilder: (context, index) {
                    final branch = _filteredBranches[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      title: Text(branch['nama_cabang'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      subtitle: Text(branch['alamat_lengkap'], style: const TextStyle(color: Colors.white54, fontSize: 12)),
                      leading: const Icon(Icons.store_rounded, color: Color(0xFFFF8C00)),
                      onTap: () {
                        widget.onSelected(
                          branch['id_cabang'].toString(),
                          branch['nama_cabang']?.toString() ?? "Cabang",
                          branch['id_owner']?.toString() ?? "",
                        );
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }
}
