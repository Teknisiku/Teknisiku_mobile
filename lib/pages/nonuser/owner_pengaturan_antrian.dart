import 'package:flutter/material.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class OwnerPengaturanAntrianPage extends StatefulWidget {
  const OwnerPengaturanAntrianPage({super.key});

  @override
  State<OwnerPengaturanAntrianPage> createState() => _OwnerPengaturanAntrianPageState();
}

class _OwnerPengaturanAntrianPageState extends State<OwnerPengaturanAntrianPage> {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";
  bool _isLoading = true;
  bool _isSaving = false;

  // Controllers
  final TextEditingController _hargaRegularController = TextEditingController();
  final TextEditingController _keteranganRegularController = TextEditingController();
  final TextEditingController _estimasiRegularController = TextEditingController();
  
  bool _isExpressActive = false;
  final TextEditingController _hargaExpressController = TextEditingController();
  final TextEditingController _keteranganExpressController = TextEditingController();
  final TextEditingController _estimasiExpressController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchSettings();
  }

  Future<void> _fetchSettings() async {
    final user = AuthService.currentUserProfile;
    var idToko = user?['id_toko'];
    final token = AuthService.accessToken;

    if (token == null) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sesi berakhir. Silakan login kembali.")));
      }
      return;
    }

    try {
      // Fallback: Jika id_toko tidak ada di profil, cari lewat cabang owner
      if (idToko == null) {
        final userId = user?['id_user'] ?? user?['id'];
        if (userId != null) {
          final branchRes = await http.get(
            Uri.parse("$gatewayUrl/cabang/owner/$userId"),
            headers: {'Authorization': 'Bearer ${token.replaceAll('"', '')}'},
          );
          if (branchRes.statusCode == 200) {
            final branchData = json.decode(branchRes.body);
            if (branchData['data'] != null && (branchData['data'] as List).isNotEmpty) {
              idToko = branchData['data'][0]['id_toko'];
            }
          }
        }
      }

      if (idToko == null) {
        throw Exception("ID Toko tidak ditemukan.");
      }

      final response = await http.get(
        Uri.parse("$gatewayUrl/toko/antrian-settings/$idToko"),
        headers: {'Authorization': 'Bearer ${token.replaceAll('"', '')}'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data != null) {
          setState(() {
            _hargaRegularController.text = (data['harga_regular'] ?? '0').toString();
            _keteranganRegularController.text = data['keterangan_regular'] ?? '';
            _estimasiRegularController.text = data['estimasi_regular'] ?? '2-4 Hari';
            
            _isExpressActive = data['is_express_active'] ?? false;
            _hargaExpressController.text = (data['harga_express'] ?? '0').toString();
            _keteranganExpressController.text = data['keterangan_express'] ?? '';
            _estimasiExpressController.text = data['estimasi_express'] ?? '< 1 Hari';
          });
        }
      } else {
        debugPrint("Error fetching settings: ${response.statusCode} - ${response.body}");
      }
    } catch (e) {
      debugPrint("Error fetching settings: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal mengambil data: $e"), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    final user = AuthService.currentUserProfile;
    var idToko = user?['id_toko'];
    final token = AuthService.accessToken;

    if (token == null) return;

    setState(() => _isSaving = true);

    try {
      // Fallback id_toko lagi untuk memastikan saat save
      if (idToko == null) {
        final userId = user?['id_user'] ?? user?['id'];
        final branchRes = await http.get(
          Uri.parse("$gatewayUrl/cabang/owner/$userId"),
          headers: {'Authorization': 'Bearer ${token.replaceAll('"', '')}'},
        );
        if (branchRes.statusCode == 200) {
          final branchData = json.decode(branchRes.body);
          if (branchData['data'] != null && (branchData['data'] as List).isNotEmpty) {
            idToko = branchData['data'][0]['id_toko'];
          }
        }
      }

      if (idToko == null) throw Exception("ID Toko tidak ditemukan.");

      final response = await http.post(
        Uri.parse("$gatewayUrl/toko/antrian-settings/$idToko"),
        headers: {
          'Authorization': 'Bearer ${token.replaceAll('"', '')}',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'harga_regular': int.tryParse(_hargaRegularController.text) ?? 0,
          'keterangan_regular': _keteranganRegularController.text,
          'estimasi_regular': _estimasiRegularController.text,
          'is_express_active': _isExpressActive,
          'harga_express': int.tryParse(_hargaExpressController.text) ?? 0,
          'keterangan_express': _keteranganExpressController.text,
          'estimasi_express': _estimasiExpressController.text,
        }),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Pengaturan berhasil disimpan"), backgroundColor: Colors.green),
          );
        }
      } else {
        final errorMsg = json.decode(response.body)['message'] ?? "Gagal menyimpan pengaturan";
        throw Exception(errorMsg);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal: $e"), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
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
        title: const Text("Pengaturan Antrian", 
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        backgroundColor: primaryBg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: accentOrange))
        : SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoCard("Tipe Antrian", "Atur harga dan estimasi waktu pengerjaan untuk setiap tipe antrian yang tersedia di tokomu."),
                const SizedBox(height: 24),

                // SECTION: REGULAR
                _buildSectionHeader("REGULAR SERVICE", accentBlue, Icons.access_time_rounded),
                const SizedBox(height: 16),
                _buildConfigContainer(
                  secondaryBg,
                  Column(
                    children: [
                      _buildTextField("Harga Tambahan (Rp)", _hargaRegularController, Icons.money, keyboardType: TextInputType.number),
                      _buildTextField("Estimasi Waktu", _estimasiRegularController, Icons.timer_outlined),
                      _buildTextField("Keterangan", _keteranganRegularController, Icons.description_outlined, maxLines: 3),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // SECTION: EXPRESS
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildSectionHeader("EXPRESS SERVICE", accentOrange, Icons.bolt_rounded),
                    Switch(
                      value: _isExpressActive,
                      onChanged: (val) => setState(() => _isExpressActive = val),
                      activeColor: accentOrange,
                      activeTrackColor: accentOrange.withOpacity(0.3),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Opacity(
                  opacity: _isExpressActive ? 1.0 : 0.4,
                  child: AbsorbPointer(
                    absorbing: !_isExpressActive,
                    child: _buildConfigContainer(
                      secondaryBg,
                      Column(
                        children: [
                          _buildTextField("Harga Tambahan (Rp)", _hargaExpressController, Icons.flash_on_rounded, keyboardType: TextInputType.number),
                          _buildTextField("Estimasi Waktu", _estimasiExpressController, Icons.speed_rounded),
                          _buildTextField("Keterangan", _keteranganExpressController, Icons.info_outline, maxLines: 3),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveSettings,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentOrange,
                      elevation: 4,
                      shadowColor: accentOrange.withOpacity(0.4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    child: _isSaving 
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text("SIMPAN PERUBAHAN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.1)),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
    );
  }

  Widget _buildInfoCard(String title, String desc) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E6AFB).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1E6AFB).withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: Color(0xFF1E6AFB), size: 20),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          Text(desc, style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13, height: 1.5)),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color color, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 10),
        Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 0.5)),
      ],
    );
  }

  Widget _buildConfigContainer(Color bgColor, Widget child) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: child,
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon, {TextInputType? keyboardType, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12, fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFF020C1B),
              prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.3), size: 18),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.05))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFFF8C00), width: 1)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            ),
          ),
        ],
      ),
    );
  }
}
