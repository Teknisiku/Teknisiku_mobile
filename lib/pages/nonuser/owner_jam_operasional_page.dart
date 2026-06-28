import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:intl/intl.dart';

class OwnerJamOperasionalPage extends StatefulWidget {
  const OwnerJamOperasionalPage({super.key});

  @override
  State<OwnerJamOperasionalPage> createState() =>
      _OwnerJamOperasionalPageState();
}

class _OwnerJamOperasionalPageState extends State<OwnerJamOperasionalPage> {
  final String gatewayUrl = dotenv.env['GATEWAY_URL'] ?? "";
  bool _isLoading = true;
  bool _isSaving = false;
  String? _idToko;

  final List<String> _hariList = [
    "Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Minggu"
  ];

  final Map<String, TextEditingController> _jamBukaControllers = {};
  final Map<String, TextEditingController> _jamTutupControllers = {};
  final Map<String, bool> _isLiburMap = {};

  @override
  void initState() {
    super.initState();
    for (var hari in _hariList) {
      _jamBukaControllers[hari] = TextEditingController(text: "08:00");
      _jamTutupControllers[hari] = TextEditingController(text: "17:00");
      _isLiburMap[hari] = false;
    }
    _initToko();
  }

  @override
  void dispose() {
    for (var c in _jamBukaControllers.values) {
      c.dispose();
    }
    for (var c in _jamTutupControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _initToko() async {
    final user = AuthService.currentUserProfile;
    var idToko = user?['id_toko'];
    final token = AuthService.accessToken;

    if (token == null) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Sesi berakhir. Silakan login kembali.")),
        );
      }
      return;
    }

    try {
      if (idToko == null) {
        final userId = user?['id_user'] ?? user?['id'];
        if (userId != null) {
          final cleanToken = token.replaceAll('"', '').trim();
          final branchRes = await http.get(
            Uri.parse("$gatewayUrl/cabang/owner/$userId"),
            headers: {'Authorization': 'Bearer $cleanToken'},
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

      debugPrint("id_toko yang akan dikirim: $idToko");
      setState(() => _idToko = idToko);
      await _fetchJamOperasional();
    } catch (e) {
      debugPrint("Error init toko: $e");
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal memuat data: $e"), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _fetchJamOperasional() async {
    if (_idToko == null) return;

    final token = AuthService.accessToken;
    if (token == null) return;

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final response = await http.get(
        Uri.parse("$gatewayUrl/jam_operasional/toko/$_idToko"),
        headers: {'Authorization': 'Bearer $cleanToken'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        for (var item in data) {
          final hari = item['hari'] as String?;
          if (hari != null && _hariList.contains(hari)) {
            setState(() {
              _isLiburMap[hari] = item['is_libur'] ?? false;
              if (item['jam_buka'] != null) {
                String jamBuka = item['jam_buka'].toString();
                if (jamBuka.length >= 5) jamBuka = jamBuka.substring(0, 5);
                _jamBukaControllers[hari]?.text = jamBuka;
              }
              if (item['jam_tutup'] != null) {
                String jamTutup = item['jam_tutup'].toString();
                if (jamTutup.length >= 5) jamTutup = jamTutup.substring(0, 5);
                _jamTutupControllers[hari]?.text = jamTutup;
              }
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching jam operasional: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveJamOperasional() async {
    if (_idToko == null) return;

    // Cegah save jika semua hari diset ke libur
    bool allLibur = _hariList.every((hari) => _isLiburMap[hari] == true);
    if (allLibur) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Minimal harus ada 1 hari buka/operasional!"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }

    final token = AuthService.accessToken;
    if (token == null) return;

    setState(() => _isSaving = true);

    try {
      final cleanToken = token.replaceAll('"', '').trim();
      final days = _hariList.map((hari) {
        return {
          'hari': hari,
          'jam_buka': _isLiburMap[hari] == true ? null : _jamBukaControllers[hari]?.text,
          'jam_tutup': _isLiburMap[hari] == true ? null : _jamTutupControllers[hari]?.text,
          'is_libur': _isLiburMap[hari] == true,
        };
      }).toList();

      final response = await http.post(
        Uri.parse("$gatewayUrl/jam_operasional/toko/$_idToko"),
        headers: {
          'Authorization': 'Bearer $cleanToken',
          'Content-Type': 'application/json',
        },
        body: json.encode(days),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Jam operasional berhasil disimpan"), backgroundColor: Colors.green),
          );
        }
      } else {
        throw Exception(json.decode(response.body)['message'] ?? "Gagal menyimpan");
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

  Future<void> _pickTime(TextEditingController controller) async {
    final now = TimeOfDay.now();
    final parsed = controller.text.isNotEmpty && controller.text.contains(':')
        ? TimeOfDay(
            hour: int.tryParse(controller.text.split(':')[0]) ?? now.hour,
            minute: int.tryParse(controller.text.split(':')[1]) ?? now.minute,
          )
        : now;

    final picked = await showTimePicker(
      context: context,
      initialTime: parsed,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: const TimePickerThemeData(
              backgroundColor: Color(0xFF0A192F),
              hourMinuteColor: Color(0xFF020C1B),
              dayPeriodColor: Color(0xFF020C1B),
              hourMinuteTextColor: Colors.white,
              dayPeriodTextColor: Colors.white,
              dialHandColor: Color(0xFFFF8C00),
              dialBackgroundColor: Color(0xFF020C1B),
              entryModeIconColor: Color(0xFFFF8C00),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final formatted = DateFormat('HH:mm').format(
        DateTime(2024, 1, 1, picked.hour, picked.minute),
      );
      controller.text = formatted;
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
        title: const Text("Jam Operasional",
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
          : _idToko == null
              ? const Center(child: Text("Toko tidak ditemukan", style: TextStyle(color: Colors.white54)))
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: accentBlue.withOpacity(0.7), size: 16),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text("Atur jam buka dan tutup toko untuk setiap hari",
                                style: TextStyle(color: Colors.white60, fontSize: 12)),
                          ),
                        ],
                      ),
                    ),

                    // Day List
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        itemCount: _hariList.length,
                        itemBuilder: (context, index) {
                          final hari = _hariList[index];
                          final isLibur = _isLiburMap[hari] ?? false;
                          final isWeekend = hari == "Sabtu" || hari == "Minggu";

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: secondaryBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isLibur
                                    ? Colors.red.withOpacity(0.2)
                                    : Colors.white.withOpacity(0.05),
                              ),
                            ),
                            child: Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: isWeekend
                                              ? accentOrange.withOpacity(0.1)
                                              : accentBlue.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Icon(
                                          isWeekend ? Icons.weekend_rounded : Icons.calendar_today_rounded,
                                          color: isWeekend ? accentOrange : accentBlue,
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(hari,
                                            style: TextStyle(
                                              color: isLibur ? Colors.white38 : Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                            )),
                                      ),
                                      GestureDetector(
                                        onTap: () => setState(() => _isLiburMap[hari] = !isLibur),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: isLibur
                                                ? Colors.red.withOpacity(0.15)
                                                : Colors.green.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(20),
                                            border: Border.all(
                                              color: isLibur
                                                  ? Colors.red.withOpacity(0.3)
                                                  : Colors.green.withOpacity(0.2),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                isLibur ? Icons.block_rounded : Icons.check_circle_outline_rounded,
                                                size: 14,
                                                color: isLibur ? Colors.red : Colors.green,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                isLibur ? "Libur" : "Buka",
                                                style: TextStyle(
                                                  color: isLibur ? Colors.red : Colors.green,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                if (!isLibur)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: _buildTimePicker(
                                            "Jam Buka",
                                            _jamBukaControllers[hari]!,
                                            Icons.wb_sunny_rounded,
                                            accentOrange,
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 8),
                                          child: Icon(Icons.arrow_forward_rounded, color: Colors.white24, size: 18),
                                        ),
                                        Expanded(
                                          child: _buildTimePicker(
                                            "Jam Tutup",
                                            _jamTutupControllers[hari]!,
                                            Icons.nightlight_round,
                                            accentBlue,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                    // Save Button
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      child: SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _saveJamOperasional,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accentOrange,
                            elevation: 4,
                            shadowColor: accentOrange.withOpacity(0.4),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text("SIMPAN PERUBAHAN",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      letterSpacing: 1.1)),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildTimePicker(String label, TextEditingController controller, IconData icon, Color color) {
    return GestureDetector(
      onTap: () => _pickTime(controller),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF020C1B),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color.withOpacity(0.6), size: 12),
                const SizedBox(width: 4),
                Text(label,
                    style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 10, fontWeight: FontWeight.w500)),
              ],
            ),
            const SizedBox(height: 6),
            Text(controller.text,
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
