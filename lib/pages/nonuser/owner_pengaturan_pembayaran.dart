import 'package:flutter/material.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/teknisi_transaksi_service.dart';
import 'package:teknisiku/service/toko_lengkap_service.dart';

class OwnerPengaturanPembayaranPage extends StatefulWidget {
  const OwnerPengaturanPembayaranPage({super.key});

  @override
  State<OwnerPengaturanPembayaranPage> createState() => _OwnerPengaturanPembayaranPageState();
}

class _OwnerPengaturanPembayaranPageState extends State<OwnerPengaturanPembayaranPage> {
  final TeknisiTransaksiService _transaksiService = TeknisiTransaksiService();
  final TokoLengkapService _tokoService = TokoLengkapService();
  
  bool _isLoading = true;
  String? _idToko;
  List<dynamic> _activeMethods = [];

  final List<Map<String, String>> _availableMethods = [
    {'jenis': 'Cash', 'penyedia': 'Tunai'},
    {'jenis': 'QRIS', 'penyedia': 'Midtrans'},
    {'jenis': 'VA', 'penyedia': 'Midtrans'},
    {'jenis': 'VA', 'penyedia': 'BRI'},
    {'jenis': 'VA', 'penyedia': 'BCA'},
    {'jenis': 'VA', 'penyedia': 'Mandiri'},
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final userId = AuthService.currentUserProfile?['id_user'];
      if (userId == null) throw "User ID tidak ditemukan";
      
      final tokoData = await _tokoService.getTokoByUserId(userId);
      if (tokoData != null) {
        _idToko = tokoData['id_toko'];
        if (_idToko != null) {
          _activeMethods = await _transaksiService.getPaymentMethods(_idToko!);
        }
      }
    } catch (e) {
      debugPrint("Error loading payment settings: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  bool _isMethodActive(String jenis, String penyedia) {
    return _activeMethods.any((m) => 
      m['jenis_pembayaran'] == jenis && m['nama_penyedia'] == penyedia && m['is_aktif'] == true
    );
  }

  Future<void> _toggleMethod(String jenis, String penyedia, bool currentStatus, {String? rek, String? qr, String? merchant}) async {
    if (_idToko == null) return;

    // Cegah user menonaktifkan metode terakhir (minimal 1 aktif)
    if (currentStatus == true) {
      final activeCount = _activeMethods.where((m) => m['is_aktif'] == true).length;
      if (activeCount <= 1) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Minimal harus ada 1 metode pembayaran yang aktif!"),
            backgroundColor: Colors.redAccent,
          )
        );
        return;
      }
    }

    final success = await _transaksiService.togglePaymentMethod(
      idToko: _idToko!,
      jenisPembayaran: jenis,
      namaPenyedia: penyedia,
      isAktif: !currentStatus,
      nomorRekening: rek,
      qrUrl: qr,
      kodeMerchant: merchant,
    );

    if (success) {
      if (!mounted) return;
      _loadData(); // Reload to get updated list
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("${!currentStatus ? 'Mengaktifkan' : 'Menonaktifkan'} $jenis ($penyedia)"))
      );
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal memperbarui pengaturan"))
      );
    }
  }

  void _showManualEditDialog(String jenis, String penyedia, Map<String, dynamic>? existing) {
    final rekController = TextEditingController(text: existing?['nomor_rekening_va'] ?? '');
    final qrController = TextEditingController(text: existing?['qr_url'] ?? '');
    final merchantController = TextEditingController(text: existing?['kode_merchant'] ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        title: Text("Konfigurasi $jenis ($penyedia)", style: const TextStyle(color: Colors.white)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (jenis == 'VA')
                TextField(
                  controller: rekController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: "Nomor Rekening", labelStyle: TextStyle(color: Colors.white60)),
                ),
              if (jenis == 'QRIS')
                TextField(
                  controller: qrController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: "URL QR Code", labelStyle: TextStyle(color: Colors.white60)),
                ),
              TextField(
                controller: merchantController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: "Kode Merchant (Opsional)", labelStyle: TextStyle(color: Colors.white60)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("BATAL")),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _toggleMethod(
                jenis, penyedia, false, // Force turn on/update
                rek: rekController.text,
                qr: qrController.text,
                merchant: merchantController.text,
              );
            }, 
            child: const Text("SIMPAN")
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);
    const Color secondaryBg = Color(0xFF0A192F);
    const Color accentOrange = Color(0xFFFF8C00);

    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        backgroundColor: primaryBg,
        elevation: 0,
        title: const Text("Pengaturan Pembayaran", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: accentOrange))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Metode Pembayaran Toko",
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Pilih metode pembayaran yang ingin Anda aktifkan untuk seluruh cabang toko Anda.",
                    style: TextStyle(color: Colors.white60, fontSize: 14),
                  ),
                  const SizedBox(height: 24),
                  ..._availableMethods.map((m) {
                    bool isActive = _isMethodActive(m['jenis']!, m['penyedia']!);
                    return _buildToggleTile(
                      m['jenis']!,
                      m['penyedia']!,
                      isActive,
                      secondaryBg,
                      accentOrange,
                    );
                  }),
                ],
              ),
            ),
    );
  }

  Widget _buildToggleTile(String jenis, String penyedia, bool isActive, Color bg, Color activeColor) {
    IconData icon = Icons.payments_rounded;
    if (jenis == 'QRIS') icon = Icons.qr_code_scanner_rounded;
    if (jenis == 'VA') icon = Icons.account_balance_rounded;

    final existing = _activeMethods.firstWhere(
      (m) => m['jenis_pembayaran'] == jenis && m['nama_penyedia'] == penyedia,
      orElse: () => null,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isActive ? activeColor.withValues(alpha: 0.3) : Colors.white10),
      ),
      child: Column(
        children: [
          SwitchListTile(
            secondary: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isActive ? activeColor.withValues(alpha: 0.1) : Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: isActive ? activeColor : Colors.white24, size: 20),
            ),
            title: Text(jenis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
            subtitle: Text(penyedia, style: const TextStyle(color: Colors.white54, fontSize: 12)),
            value: isActive,
            activeThumbColor: activeColor,
            onChanged: (val) => _toggleMethod(jenis, penyedia, isActive),
          ),
          if (isActive)
            Padding(
              padding: const EdgeInsets.only(left: 70, right: 16, bottom: 16),
              child: Row(
                children: [
                  if (penyedia == 'Midtrans')
                    const Expanded(
                      child: Text("Otomatis oleh Midtrans", style: TextStyle(color: Colors.green, fontSize: 11, fontStyle: FontStyle.italic)),
                    )
                  else if (jenis != 'Cash')
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _showManualEditDialog(jenis, penyedia, existing),
                        child: Row(
                          children: [
                            const Text("Konfigurasi Manual", style: TextStyle(color: Color(0xFF1E6AFB), fontSize: 12, fontWeight: FontWeight.bold)),
                            const SizedBox(width: 4),
                            Icon(Icons.edit_note_rounded, color: const Color(0xFF1E6AFB).withValues(alpha: 0.7), size: 18),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
