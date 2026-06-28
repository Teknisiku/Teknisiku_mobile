import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/teknisi_transaksi_service.dart';
import 'package:teknisiku/service/teknisi_service.dart';
import 'package:teknisiku/pages/nonuser/teknisi_pilih_item_page.dart';

class TeknisiTransaksiPage extends StatefulWidget {
  final String idTransaksi;
  const TeknisiTransaksiPage({super.key, required this.idTransaksi});

  @override
  State<TeknisiTransaksiPage> createState() => _TeknisiTransaksiPageState();
}

class _TeknisiTransaksiPageState extends State<TeknisiTransaksiPage> {
  final TeknisiTransaksiService _transaksiService = TeknisiTransaksiService();
  final TeknisiService _teknisiService = TeknisiService();
  
  Map<String, dynamic>? _transaksi;
  String? _idTeknisi;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isAktif = true;

  List<Map<String, dynamic>> _selectedLayanan = [];
  List<Map<String, dynamic>> _selectedProduk = [];
  bool _isModified = false;

  final List<String> _statusSteps = ['menunggu', 'menunggu verifikasi', 'dalam antrian', 'dikerjakan', 'menunggu pembayaran', 'selesai'];

  StreamSubscription<List<Map<String, dynamic>>>? _transaksiSub;
  StreamSubscription<List<Map<String, dynamic>>>? _layananSub;
  StreamSubscription<List<Map<String, dynamic>>>? _produkSub;
  StreamSubscription<List<Map<String, dynamic>>>? _notifSub;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _fetchData();
    _setupRealtime();
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted && !_isSaving && !_isModified) {
        _fetchData(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _transaksiSub?.cancel();
    _layananSub?.cancel();
    _produkSub?.cancel();
    _notifSub?.cancel();
    _pollingTimer?.cancel();
    _debounceTimer?.cancel();
    super.dispose();
  }

  Timer? _debounceTimer;

  void _setupRealtime() {
    void onRealtimeUpdate(String source) {
      if (!mounted) return;
      if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
      _debounceTimer = Timer(const Duration(milliseconds: 1500), () {
        if (mounted && !_isLoading) {
          _fetchData(silent: true);
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Memperbarui data pesanan...'),
              backgroundColor: Color(0xFFFF8C00),
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      });
    }

    try {
      _transaksiSub = Supabase.instance.client
          .from('transaksi')
          .stream(primaryKey: ['id_transaksi'])
          .eq('id_transaksi', widget.idTransaksi)
          .listen((_) => onRealtimeUpdate('transaksi'));
    } catch (e) {
      debugPrint('Realtime stream transaksi tidak tersedia: $e');
    }

    try {
      _layananSub = Supabase.instance.client
          .from('layanan_servis')
          .stream(primaryKey: ['id'])
          .eq('id_transaksi', widget.idTransaksi)
          .listen((_) => onRealtimeUpdate('layanan'));
    } catch (e) {
      debugPrint('Realtime stream layanan_servis tidak tersedia: $e');
    }

    try {
      _produkSub = Supabase.instance.client
          .from('detail_transaksi')
          .stream(primaryKey: ['id'])
          .eq('id_transaksi', widget.idTransaksi)
          .listen((_) => onRealtimeUpdate('produk'));
    } catch (e) {
      debugPrint('Realtime stream detail_transaksi tidak tersedia: $e');
    }

    try {
      final userId = AuthService.currentUserProfile?['id_user']?.toString();
      if (userId != null) {
        _notifSub = Supabase.instance.client
            .from('notifikasi')
            .stream(primaryKey: ['id'])
            .eq('id_user', userId)
            .listen((_) => onRealtimeUpdate('notifikasi'));
      }
    } catch (e) {
      debugPrint('Realtime stream notifikasi tidak tersedia: $e');
    }
  }

  Future<void> _fetchData({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);
    try {
      final data = await _transaksiService.getDetailTransaksi(widget.idTransaksi);
      final userId = AuthService.currentUserProfile?['id_user'];
      
      if (userId == null) throw "User ID tidak ditemukan";
      final techProfile = await _teknisiService.getDetailTeknisi(userId);
      
      if (mounted) {
        setState(() {
          _transaksi = data;
          _idTeknisi = techProfile?['id_teknisi'];
          _isAktif = techProfile?['status_aktif'] == true;
          
          if (data != null && !_isModified) {
            _selectedLayanan = List<Map<String, dynamic>>.from(data['layanan_servis'] ?? []);
            _selectedProduk = List<Map<String, dynamic>>.from(data['detail_transaksi'] ?? []);
          }
          if (!silent) _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() { if (!silent) _isLoading = false; });
        if (!silent) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal memuat data: $e")));
        }
      }
    }
  }

  /// Membuka WhatsApp menuju nomor telepon pelanggan.
  /// Menerima format nomor lokal (08xx) maupun internasional (+62/62xx).
  Future<void> _bukaWhatsapp(String? noTelp) async {
    if (noTelp == null || noTelp.trim().isEmpty || noTelp.trim() == '-') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nomor telepon pelanggan tidak tersedia')),
      );
      return;
    }

    final cleaned = noTelp.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nomor telepon tidak valid')),
      );
      return;
    }

    final String waNumber = cleaned.startsWith('0')
        ? '62${cleaned.substring(1)}'
        : (cleaned.startsWith('62') ? cleaned : '62$cleaned');

    final uri = Uri.parse('https://wa.me/$waNumber');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka WhatsApp')),
      );
    }
  }

  void _navigateToPilihItem() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const TeknisiPilihItemPage()),
    );

    if (result != null) {
      setState(() {
        if (result['type'] == 'jasa') {
          _selectedLayanan.add({
            'id_katalog_jasa': result['data']['id_katalog_jasa'],
            'harga_jasa': result['data']['estimasi_harga'],
            'katalog_jasa': result['data']
          });
        } else {
          _selectedProduk.add({
            'id_katalog_produk': result['data']['id_katalog_produk'],
            'harga_produk': result['data']['estimasi_harga'],
            'jumlah': 1,
            'katalog_produk': result['data']
          });
        }
        _isModified = true;
      });
    }
  }

  Future<void> _handleAction(Future<bool> Function() action, String successMsg) async {
    setState(() => _isSaving = true);
    final success = await action();
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(successMsg)));
      setState(() => _isModified = false);
      await _fetchData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal melakukan aksi")));
    }
    setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF020C1B),
        body: Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00))),
      );
    }

    if (_transaksi == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF020C1B),
        body: Center(child: Text("Transaksi tidak ditemukan", style: TextStyle(color: Colors.white))),
      );
    }

    final String status = _transaksi?['status_servis']?.toString() ?? 'menunggu';
    final String idTrxDisplay = _transaksi?['id_transaksi']?.toString() ?? "00000000";
    final String idTeknisiTrx = _transaksi?['id_teknisi']?.toString() ?? "";
    final isAssignedToMe = _idTeknisi != null && idTeknisiTrx == _idTeknisi;
    final isNotTaken = idTeknisiTrx.isEmpty || idTeknisiTrx == "null";
    
    bool canChangeItems = (status == 'menunggu' || status == 'menunggu verifikasi' || status == 'dikerjakan') && status != 'verifikasi_perubahan' && isAssignedToMe && _isAktif;
    bool canExitOrCancel = (status == 'menunggu'); 
    bool isReadOnly = (status == 'selesai' || status == 'dibatalkan' || !_isAktif);

    final String noTelpPelanggan = _transaksi?['pengguna']?['no_telp']?.toString() ?? '';

    final List gambarKonsultasi = (_transaksi?['gambar_konsultasi'] is List)
        ? _transaksi!['gambar_konsultasi'] as List
        : [];

    final String deskripsiKonsultasi =
        (_transaksi?['deskripsi_konsultasi'] != null &&
                _transaksi!['deskripsi_konsultasi'].toString().isNotEmpty)
            ? _transaksi!['deskripsi_konsultasi'].toString()
            : "Tidak ada deskripsi konsultasi";

    final String tipeAntrian =
        (_transaksi?['tipe_antrian'] ?? 'regular').toString().toLowerCase();

    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF020C1B),
        elevation: 0,
        centerTitle: true,
        title: const Text("Pengerjaan Servis", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20), onPressed: () => Navigator.pop(context)),
      ),
      body: RefreshIndicator(
        color: const Color(0xFFFF8C00),
        backgroundColor: const Color(0xFF020C1B),
        onRefresh: () => _fetchData(silent: false),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // TIMELINE PROGRESS
              _buildTimeline(status),
              const SizedBox(height: 32),
            
            // STATUS HEADER
            _buildStatusHeader(status, idTrxDisplay),
            const SizedBox(height: 24),

            if (!_isAktif) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.block, color: Colors.redAccent),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "Akun teknisi Anda sedang dinonaktifkan. Anda tidak dapat melakukan perubahan pada pesanan ini.",
                        style: TextStyle(color: Colors.redAccent, fontSize: 13, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ] else if (canExitOrCancel && status == 'menunggu') ...[
              if (isAssignedToMe)
                _buildBodyButton(
                  "KELUAR DARI PESANAN INI", 
                  Colors.redAccent, 
                  Icons.exit_to_app_rounded, 
                  () => _showConfirmationDialog(
                    title: "Keluar dari Pesanan",
                    message: "Apakah Anda yakin ingin keluar dari pesanan ini? Pesanan ini akan tersedia kembali untuk teknisi lain.",
                    onConfirm: () => _handleAction(() => _transaksiService.lepasPesanan(widget.idTransaksi), "Berhasil keluar dari pesanan"),
                  ),
                )
              else if (isNotTaken)
                _buildBodyButton(
                  "AMBIL & KERJAKAN PESANAN", 
                  const Color(0xFF1E6AFB), 
                  Icons.handyman_rounded, 
                  _idTeknisi == null 
                    ? () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profile teknisi tidak ditemukan")))
                    : () => _handleAction(() => _transaksiService.ambilPesanan(widget.idTransaksi, _idTeknisi!), "Berhasil mengambil pesanan")
                ),
              const SizedBox(height: 24),
            ],

            // CUSTOMER & DEVICE INFO
            _buildSectionTitle("Informasi Pelanggan"),
            _buildInfoCard(
              title: _transaksi?['pengguna']?['nama']?.toString() ?? "-",
              subtitle: "Pemilik Perangkat",
              icon: Icons.person_rounded,
              extra: noTelpPelanggan.isNotEmpty ? noTelpPelanggan : "-",
              trailing: _buildWhatsappButton(noTelpPelanggan),
              imageUrl: _transaksi?['pengguna']?['gambar_profile']?.toString(),
            ),
            const SizedBox(height: 12),
            _buildDeviceCard(_transaksi?['perangkat']),
            const SizedBox(height: 24),

            // MENU ANTRIAN
            _buildSectionTitle("Menu Antrian"),
            Row(children: [
              Expanded(
                child: _buildAntrianCard(
                  "Regular", "Gratis", "1 - 2 Hari",
                  tipeAntrian == 'regular',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildAntrianCard(
                  "Express", "Rp. 25.000", "< 1 Hari",
                  tipeAntrian == 'express',
                ),
              ),
            ]),
            const SizedBox(height: 24),

            // FOTO KERUSAKAN
            if (gambarKonsultasi.isNotEmpty) ...[
              _buildSectionTitle("Foto Kerusakan"),
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: gambarKonsultasi.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final img = gambarKonsultasi[index];
                    final String url = img is Map
                        ? (img['url_gambar']?.toString() ?? '')
                        : '';
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        url,
                        width: 200,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 200,
                          color: Colors.white10,
                          child: const Icon(Icons.broken_image, color: Colors.white24),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],

            // DESKRIPSI KONSULTASI
            _buildSectionTitle("Deskripsi Konsultasi"),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0A192F),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.05)),
              ),
              child: Text(
                deskripsiKonsultasi,
                style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
              ),
            ),
            const SizedBox(height: 24),
            
            // ITEMS LIST
            _buildSectionTitle("Daftar Pekerjaan & Komponen"),
            _buildItemsContainer(canChangeItems, status),
            const SizedBox(height: 24),

            // TOTAL SECTION
            _buildTotalCard(),
            const SizedBox(height: 32),

            // FOOTER ACTIONS
            _buildFooterActions(status, isAssignedToMe, isReadOnly),
            const SizedBox(height: 40),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildWhatsappButton(String noTelp) {
    return GestureDetector(
      onTap: () => _bukaWhatsapp(noTelp),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF25D366).withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF25D366).withOpacity(0.4)),
        ),
        child: const Icon(Icons.chat_outlined, color: Color(0xFF25D366), size: 20),
      ),
    );
  }

  Widget _buildAntrianCard(String title, String price, String time, bool active) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF0A192F) : const Color(0xFF0A192F).withOpacity(0.4),
          border: active ? Border.all(color: const Color(0xFF1E6AFB), width: 1.5) : Border.all(color: const Color(0xFF1E6AFB).withOpacity(0.15)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(children: [
          Text(title,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 4),
          Text(price,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 5),
          const Text("Estimasi",
              style: TextStyle(color: Colors.grey, fontSize: 10)),
          Text(time,
              style: const TextStyle(color: Colors.white, fontSize: 12)),
        ]),
      );

  Widget _buildTimeline(String currentStatus) {
    int currentIndex = _statusSteps.indexOf(currentStatus);
    if (currentStatus == 'dibatalkan') currentIndex = -1;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("PROGRES PENGERJAAN", style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            Text(
              currentStatus == 'dibatalkan' ? "DIBATALKAN" : "TAHAP ${currentIndex + 1} DARI ${_statusSteps.length}",
              style: const TextStyle(color: Color(0xFFFF8C00), fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: List.generate(_statusSteps.length, (index) {
            bool isCompleted = index <= currentIndex;
            bool isCurrent = index == currentIndex;
            bool isLast = index == _statusSteps.length - 1;
            String label = "";
            switch(_statusSteps[index]) {
              case 'menunggu': label = "Draft"; break;
              case 'menunggu verifikasi': label = "Verif"; break;
              case 'dalam antrian': label = "Antri"; break;
              case 'dikerjakan': label = "Proses"; break;
              case 'menunggu pembayaran': label = "Bayar"; break;
              case 'selesai': label = "Selesai"; break;
            }

            return Expanded(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 3, 
                          decoration: BoxDecoration(
                            color: index == 0 ? Colors.transparent : (index <= currentIndex ? const Color(0xFFFF8C00) : Colors.white10),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: isCompleted ? const Color(0xFFFF8C00) : const Color(0xFF0A192F),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isCompleted ? const Color(0xFFFF8C00) : Colors.white24, 
                            width: isCurrent ? 3 : 2,
                          ),
                          boxShadow: isCurrent ? [
                            BoxShadow(color: const Color(0xFFFF8C00).withOpacity(0.3), blurRadius: 10, spreadRadius: 2)
                          ] : null,
                        ),
                        child: isCompleted && !isCurrent
                          ? const Icon(Icons.check, size: 16, color: Colors.white) 
                          : Center(
                              child: Text(
                                "${index + 1}", 
                                style: TextStyle(
                                  color: isCompleted ? Colors.white : Colors.white24, 
                                  fontSize: 10, 
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                      ),
                      Expanded(
                        child: Container(
                          height: 3, 
                          decoration: BoxDecoration(
                            color: isLast ? Colors.transparent : (index < currentIndex ? const Color(0xFFFF8C00) : Colors.white10),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    label, 
                    style: TextStyle(
                      color: isCompleted ? Colors.white : Colors.grey, 
                      fontSize: 9, 
                      fontWeight: isCompleted ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }

  double _parsePrice(dynamic val) {
    if (val == null) return 0.0;
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val) ?? 0.0;
    return 0.0;
  }

  void _showPriceEditDialog(String name, double currentPrice, Function(double) onUpdate) {
    final TextEditingController controller = TextEditingController(text: currentPrice.toInt().toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Ubah Harga $name", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: "Harga Jasa (Rp)",
            labelStyle: TextStyle(color: Colors.grey),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF8C00))),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("BATAL", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF8C00), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () {
              final String cleanedText = controller.text.replaceAll(RegExp(r'[^0-9]'), '');
              final double? val = double.tryParse(cleanedText);
              if (val != null) {
                onUpdate(val);
              }
              Navigator.pop(context);
            },
            child: const Text("SIMPAN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showConfirmationDialog({
    required String title,
    required String message,
    required VoidCallback onConfirm,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        content: Text(message, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("BATAL", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent, 
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
            ),
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            child: const Text("YA, YAKIN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusHeader(String status, String id) {
    Color color = const Color(0xFFFF8C00);
    if (status == 'selesai') color = Colors.green;
    if (status == 'dibatalkan') color = Colors.redAccent;
    if (status == 'dikerjakan') color = const Color(0xFF1E6AFB);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, spreadRadius: 0),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Invoice Number", style: TextStyle(color: Colors.grey, fontSize: 10)),
              Text("#${id.substring(0, id.length > 8 ? 8 : id.length).toUpperCase()}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(status.toUpperCase(), style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInfoCard({required String title, required String subtitle, required IconData icon, required String extra, Widget? trailing, String? imageUrl}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFFF8C00).withOpacity(0.1), 
              borderRadius: BorderRadius.circular(12),
              image: imageUrl != null && imageUrl.isNotEmpty
                  ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover)
                  : null,
            ),
            child: imageUrl != null && imageUrl.isNotEmpty
                ? null
                : Icon(icon, color: const Color(0xFFFF8C00), size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 10)),
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                Text(extra, style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            trailing,
          ],
        ],
      ),
    );
  }

  Widget _buildDeviceStatusBadge(String status) {
    Color backgroundColor;
    Color textColor;
    String label;

    switch (status.toLowerCase()) {
      case "normal":
        backgroundColor = Colors.green.withOpacity(0.15);
        textColor = Colors.green;
        label = "Normal";
        break;
      case "menunggu":
      case "dalam antrian":
      case "dikerjakan":
        backgroundColor = const Color(0xFFFF8C00).withOpacity(0.15);
        textColor = const Color(0xFFFF8C00);
        label = "Sedang Diperbaiki";
        break;
      case "selesai":
        backgroundColor = const Color(0xFF1E6AFB).withOpacity(0.15);
        textColor = const Color(0xFF1E6AFB);
        label = "Selesai Servis";
        break;
      case "dibatalkan":
        backgroundColor = Colors.red.withOpacity(0.15);
        textColor = Colors.red;
        label = "Dibatalkan";
        break;
      default:
        backgroundColor = Colors.grey.withOpacity(0.15);
        textColor = Colors.grey;
        label = status.toUpperCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildDeviceCard(Map<String, dynamic>? perangkat) {
    if (perangkat == null) return const SizedBox();
    
    final String nama = perangkat['nama']?.toString() ?? '-';
    final String merk = perangkat['merk']?.toString() ?? '';
    final String model = perangkat['model']?.toString() ?? '';
    final String sn = perangkat['serial_number']?.toString() ?? perangkat['sn']?.toString() ?? '-';
    final String deskripsi = perangkat['deskripsi']?.toString() ?? '';
    final String? foto = perangkat['foto_perangkat']?.toString();
    final String status = (perangkat['status'] ?? 'normal').toString();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: foto != null && foto.isNotEmpty
                    ? Image.network(
                        foto,
                        width: 70,
                        height: 70,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 70,
                          height: 70,
                          color: Colors.white10,
                          child: const Icon(Icons.devices, color: Colors.white54),
                        ),
                      )
                    : Container(
                        width: 70,
                        height: 70,
                        color: Colors.white10,
                        child: const Icon(Icons.devices, color: Colors.white54),
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDeviceStatusBadge(status),
                    const SizedBox(height: 8),
                    Text(
                      nama,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "$merk $model".trim(),
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(color: Colors.white10, height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Serial Number (S/N)", style: TextStyle(color: Colors.grey, fontSize: 12)),
              Text(sn, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
            ],
          ),
          if (deskripsi.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text("Deskripsi / Spesifikasi", style: TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 4),
            Text(
              deskripsi,
              style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemsContainer(bool canEdit, String status) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        children: [
          if (_selectedLayanan.isEmpty && _selectedProduk.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: Text("Belum ada rincian pengerjaan", style: TextStyle(color: Colors.grey, fontSize: 12))),
            ),
          
          ..._selectedLayanan.map((l) {
            final harga = _parsePrice(l['harga_jasa'] ?? l['katalog_jasa']?['estimasi_harga']);
            final nama = (l['katalog_jasa']?['nama_layanan'] ?? l['katalog_jasa']?['nama_jasa'])?.toString() ?? "Layanan Jasa";
            final bool? isVerify = l['is_verify'] != null ? l['is_verify'] as bool : null;
            return _buildItemRow(
              nama, 
              harga, 
              canEdit, 
              () {
                setState(() { _selectedLayanan.remove(l); _isModified = true; });
              },
              onUpdatePrice: canEdit ? (newPrice) {
                setState(() {
                  l['harga_jasa'] = newPrice;
                  _isModified = true;
                });
              } : null,
              isVerify: isVerify,
            );
          }),

          ..._selectedProduk.map((p) {
            final hargaSatuan = _parsePrice(p['harga_produk'] ?? p['katalog_produk']?['estimasi_harga']);
            final qty = p['jumlah'] ?? 1;
            final nama = p['katalog_produk']?['nama_produk']?.toString() ?? "Komponen/Produk";
            final bool? isVerify = p['is_verify'] != null ? p['is_verify'] as bool : null;
            return _buildItemRow("$nama", hargaSatuan * qty, canEdit, () {
               setState(() { _selectedProduk.remove(p); _isModified = true; });
            }, onUpdateQty: (val) {
              setState(() { p['jumlah'] = val; _isModified = true; });
            }, currentQty: qty, isVerify: isVerify);
          }),

          if (canEdit) 
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _navigateToPilihItem,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_circle_outline_rounded, color: Color(0xFFFF8C00), size: 20),
                      SizedBox(width: 10),
                      Text("TAMBAH ITEM BARU", style: TextStyle(color: Color(0xFFFF8C00), fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildItemRow(
    String name, 
    double price, 
    bool canEdit, 
    VoidCallback onDelete, {
    Function(int)? onUpdateQty, 
    int? currentQty,
    Function(double)? onUpdatePrice,
    bool? isVerify,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.05))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(name, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                    ),
                    if (isVerify != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isVerify ? Colors.green.withOpacity(0.15) : Colors.orange.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: isVerify ? Colors.green.withOpacity(0.4) : Colors.orange.withOpacity(0.4),
                          ),
                        ),
                        child: Text(
                          isVerify ? 'Disetujui' : 'Belum Disetujui',
                          style: TextStyle(
                            color: isVerify ? Colors.greenAccent : Colors.orangeAccent,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      "Rp ${NumberFormat('#,###', 'id').format(price)}", 
                      style: const TextStyle(color: Color(0xFFFF8C00), fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    if (onUpdatePrice != null && canEdit) ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _showPriceEditDialog(name, price, onUpdatePrice),
                        child: const Icon(Icons.edit_rounded, color: Colors.white70, size: 16),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (onUpdateQty != null && canEdit) 
            Container(
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFFF8C00).withOpacity(0.08), 
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline, color: Colors.white70, size: 24), 
                    onPressed: currentQty! > 1 ? () => onUpdateQty(currentQty - 1) : null,
                    padding: const EdgeInsets.all(8),
                    constraints: const BoxConstraints(),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      "$currentQty", 
                      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline, color: Color(0xFFFF8C00), size: 24), 
                    onPressed: () => onUpdateQty(currentQty + 1),
                    padding: const EdgeInsets.all(8),
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
          if (canEdit) 
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 26), 
              onPressed: onDelete,
              padding: const EdgeInsets.all(8),
              constraints: const BoxConstraints(),
            ),
        ],
      ),
    );
  }

  Widget _buildTotalCard() {
    double total = 0;
    for (var l in _selectedLayanan) { total += _parsePrice(l['harga_jasa'] ?? l['katalog_jasa']?['estimasi_harga']); }
    for (var p in _selectedProduk) { total += _parsePrice(p['harga_produk'] ?? p['katalog_produk']?['estimasi_harga']) * (p['jumlah'] ?? 1); }

    // TAMBAHKAN BIAYA ANTRIAN
    double feeAntrian = 0;
    final String tipe = _transaksi?['tipe_antrian']?.toString().toLowerCase() ?? 'regular';
    if (tipe == 'express') {
      feeAntrian = _parsePrice(_transaksi?['antrian_settings']?['harga_express'] ?? 25000);
    } else {
      feeAntrian = _parsePrice(_transaksi?['antrian_settings']?['harga_regular'] ?? 0);
    }
    total += feeAntrian;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFFFF8C00).withOpacity(0.25), const Color(0xFFFF8C00).withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFF8C00).withOpacity(0.4), width: 1.5),
      ),
      child: Column(
        children: [
          if (feeAntrian > 0) ...[
             Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Biaya Antrian ($tipe)", style: const TextStyle(color: Colors.white70, fontSize: 12)),
                Text("Rp ${NumberFormat('#,###', 'id').format(feeAntrian)}", style: const TextStyle(color: Colors.white, fontSize: 12)),
              ],
            ),
            const Divider(color: Colors.white10, height: 20),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Total Estimasi", style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500)),
                  Text("Pembayaran", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              Text(NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0).format(total), style: const TextStyle(color: Color(0xFFFF8C00), fontSize: 24, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBodyButton(String label, Color color, IconData icon, VoidCallback onPressed) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.5), width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 12),
              Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 0.5)),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmNextStep(String label, String status) {
    String description = "";
    switch(status) {
      case 'menunggu': description = "Kirimkan daftar pekerjaan dan komponen kepada pelanggan untuk disetujui."; break;
      case 'dalam antrian': description = "Anda akan mulai mengerjakan pesanan ini sekarang."; break;
      case 'dikerjakan': description = "Selesaikan pengerjaan dan arahkan pelanggan untuk melakukan pembayaran."; break;
      case 'menunggu pembayaran': description = "Konfirmasi bahwa pelanggan telah membayar secara tunai."; break;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(description, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("BATAL", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () {
              Navigator.pop(context);
              _handleAction(() => _transaksiService.lanjutkanStep(widget.idTransaksi), "Status berhasil diperbarui");
            },
            child: const Text("LANJUTKAN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showPaymentSelection() async {
    final String? idToko = _transaksi?['cabang']?['id_toko']?.toString();
    if (idToko == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("ID Toko tidak ditemukan")));
      return;
    }

    setState(() => _isSaving = true);
    final methods = await _transaksiService.getPaymentMethods(idToko);
    setState(() => _isSaving = false);

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0A192F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        bool hasCash = methods.any((m) => m['jenis_pembayaran'] == 'Cash');
        
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Pilih Metode Pembayaran", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              if (!hasCash)
                _buildPaymentMethodTile("Tunai / Cash", Icons.payments_rounded, () {
                  Navigator.pop(context);
                  _handleAction(() => _transaksiService.lanjutkanStep(widget.idTransaksi), "Berhasil beralih ke pembayaran tunai");
                }),
              ...methods.map((m) {
                IconData icon = Icons.payments_rounded;
                if (m['jenis_pembayaran'] == 'QRIS') icon = Icons.qr_code_scanner_rounded;
                if (m['jenis_pembayaran'] == 'VA') icon = Icons.account_balance_rounded;
                
                return _buildPaymentMethodTile(
                  "${m['jenis_pembayaran']} (${m['nama_penyedia']})", 
                  icon, 
                  () {
                    Navigator.pop(context);
                    if (m['nama_penyedia'] == 'Midtrans') {
                      _processMidtransPayment();
                    } else if (m['jenis_pembayaran'] == 'Cash') {
                      _handleAction(() => _transaksiService.lanjutkanStep(widget.idTransaksi), "Berhasil beralih ke pembayaran tunai");
                    }
                  }
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPaymentMethodTile(String title, IconData icon, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFFFF8C00)),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Future<void> _processMidtransPayment() async {
    setState(() => _isSaving = true);
    double total = 0;
    for (var l in _selectedLayanan) { total += _parsePrice(l['harga_jasa'] ?? l['katalog_jasa']?['estimasi_harga']); }
    for (var p in _selectedProduk) { total += _parsePrice(p['harga_produk'] ?? p['katalog_produk']?['estimasi_harga']) * (p['jumlah'] ?? 1); }

    final result = await _transaksiService.createMidtransTransaction(
      idTransaksi: widget.idTransaksi,
      amount: total,
      customerDetails: {
        'first_name': _transaksi?['pengguna']?['nama'] ?? 'Pelanggan',
        'phone': _transaksi?['pengguna']?['no_telp'] ?? '',
      },
      itemDetails: [
        ..._selectedLayanan.map((l) => {
          'id': l['id_katalog_jasa'].toString(),
          'price': _parsePrice(l['harga_jasa'] ?? l['katalog_jasa']?['estimasi_harga']),
          'quantity': 1,
          'name': l['katalog_jasa']?['nama_layanan'] ?? 'Jasa'
        }),
        ..._selectedProduk.map((p) => {
          'id': p['id_katalog_produk'].toString(),
          'price': _parsePrice(p['harga_produk'] ?? p['katalog_produk']?['estimasi_harga']),
          'quantity': p['jumlah'] ?? 1,
          'name': p['katalog_produk']?['nama_produk'] ?? 'Produk'
        }),
      ]
    );

    if (result != null && result['redirect_url'] != null) {
      final url = Uri.parse(result['redirect_url']);
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
        await _transaksiService.lanjutkanStep(widget.idTransaksi);
        await _fetchData();
      } else {
         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Tidak dapat membuka URL pembayaran")));
      }
    } else {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal membuat transaksi Midtrans")));
    }
    setState(() => _isSaving = false);
  }

  Widget _buildFooterActions(String status, bool isAssignedToMe, bool isReadOnly) {
    if (_isSaving) return const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00)));
    if (isReadOnly) return const SizedBox();

    if (!isAssignedToMe) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF1E6AFB).withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF1E6AFB).withOpacity(0.3)),
        ),
        child: const Row(
          children: [
            Icon(Icons.info_outline_rounded, color: Color(0xFF1E6AFB), size: 24),
            SizedBox(width: 14),
            Expanded(child: Text("Anda harus mengambil pesanan ini terlebih dahulu sebelum dapat melanjutkan ke tahap berikutnya.", style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4))),
          ],
        ),
      );
    }

    if (status == 'menunggu verifikasi') {
       return Column(
        children: [
          if (_isModified)
            _buildPrimaryButton(
              "SIMPAN PERUBAHAN", 
              const Color(0xFFFF8C00), 
              () => _handleAction(() => _transaksiService.simpanPesanan(widget.idTransaksi, _selectedLayanan, _selectedProduk), "Pesanan berhasil diperbarui"),
              icon: Icons.save_rounded,
            )
          else
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFFF8C00).withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFF8C00).withOpacity(0.3)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.hourglass_empty_rounded, color: Color(0xFFFF8C00), size: 24),
                  SizedBox(width: 14),
                  Expanded(child: Text("Menunggu persetujuan pelanggan. Anda dapat mengubah item jika diperlukan.", style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4))),
                ],
              ),
            ),
        ],
      );
    }

    if (status == 'menunggu pembayaran') {
      final String? metodeBayar = _transaksi?['metode_bayar']?.toString().toLowerCase();

      if (metodeBayar == null || metodeBayar.isEmpty) {
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF1E6AFB).withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF1E6AFB).withOpacity(0.3)),
          ),
          child: const Row(
            children: [
              Icon(Icons.hourglass_empty_rounded, color: Color(0xFF1E6AFB), size: 24),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Menunggu Pemilihan Metode Pembayaran",
                      style: TextStyle(color: Color(0xFF1E6AFB), fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Pelanggan sedang memilih metode pembayaran. Tombol konfirmasi akan muncul setelah metode pembayaran dipilih.",
                      style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      } else if (metodeBayar.contains('cash') || metodeBayar.contains('tunai')) {
        return _buildPrimaryButton(
          "KONFIRMASI PEMBAYARAN TUNAI",
          Colors.green,
          () => _confirmNextStep("Konfirmasi Pembayaran", status),
          icon: Icons.verified_rounded,
        );
      } else {
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF1E6AFB).withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF1E6AFB).withOpacity(0.3)),
          ),
          child: const Row(
            children: [
              Icon(Icons.hourglass_empty_rounded, color: Color(0xFF1E6AFB), size: 24),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Menunggu Pembayaran",
                      style: TextStyle(color: Color(0xFF1E6AFB), fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Pelanggan sedang melakukan pembayaran secara online. Status akan berubah otomatis setelah pembayaran dikonfirmasi.",
                      style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }
    }

    if (status == 'verifikasi_perubahan') {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFFF8C00).withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFF8C00).withOpacity(0.3)),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.hourglass_empty_rounded, color: Color(0xFFFF8C00), size: 24),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Menunggu Persetujuan Perubahan",
                    style: TextStyle(color: Color(0xFFFF8C00), fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  SizedBox(height: 4),
                  Text(
                    "Perubahan biaya telah dikirim ke pengguna untuk disetujui. Anda tidak dapat mengubah item sampai pengguna merespons.",
                    style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    String nextLabel = "";
    IconData nextIcon = Icons.arrow_forward_rounded;
    Color nextColor = Colors.green;

    switch(status) {
      case 'menunggu': 
        nextLabel = "AJUKAN PENAWARAN"; 
        nextIcon = Icons.send_rounded;
        break;
      case 'dalam antrian': 
        nextLabel = "MULAI KERJAKAN"; 
        nextIcon = Icons.play_arrow_rounded;
        break;
      case 'dikerjakan': 
        nextLabel = "SELESAIKAN PENGERJAAN"; 
        nextIcon = Icons.check_circle_rounded;
        break;
    }
    
    return Column(
      children: [
        if (_isModified)
          _buildPrimaryButton(
            "SIMPAN PERUBAHAN", 
            const Color(0xFFFF8C00), 
            () => _handleAction(() => _transaksiService.simpanPesanan(widget.idTransaksi, _selectedLayanan, _selectedProduk), "Pesanan berhasil diperbarui"),
            icon: Icons.save_rounded,
          )
        else
          _buildPrimaryButton(
            nextLabel, 
            nextColor, 
            () => _confirmNextStep(nextLabel, status),
            icon: nextIcon,
          ),
        
        if (status == 'menunggu' && !_isModified) ...[
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => _showConfirmationDialog(
              title: "Batalkan Pesanan",
              message: "Apakah Anda yakin ingin membatalkan pesanan ini? Tindakan ini tidak dapat dibatalkan.",
              onConfirm: () => _handleAction(() => _transaksiService.batalkanPesanan(widget.idTransaksi), "Pesanan telah dibatalkan"),
            ),
            child: const Text("BATALKAN PESANAN INI", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1.2)),
          ),
        ]
      ],
    );
  }

  Widget _buildPrimaryButton(String label, Color color, VoidCallback onPressed, {IconData? icon}) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 8,
          shadowColor: color.withOpacity(0.5),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 12),
            ],
            Flexible(
              child: Text(
                label, 
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 1.2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
 
