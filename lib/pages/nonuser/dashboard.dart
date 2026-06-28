import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/teknisi_service.dart';
import 'package:teknisiku/service/teknisi_antrian_service.dart';
import 'package:teknisiku/pages/nonuser/teknisi_transaksi.dart';

class NonUserDashboardPage extends StatefulWidget {
  const NonUserDashboardPage({super.key});

  @override
  State<NonUserDashboardPage> createState() => _NonUserDashboardPageState();
}

class _NonUserDashboardPageState extends State<NonUserDashboardPage> with AutomaticKeepAliveClientMixin {
  bool _isLoading = true;
  bool _isAktif = true;
  String _namaCabang = "-";
  String _jamOperasionalHariIni = "-";

  int _totalAntrian = 0;
  int _totalRegular = 0;
  int _totalExpress = 0;
  Map<String, dynamic>? _teknisiData;
  List<Map<String, dynamic>> _allAntrian = [];
  List<Map<String, dynamic>> _filteredAntrian = [];

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _filterAntrian = 'Semua';

  final List<Map<String, String>> _filterOptions = [
    {'label': 'Semua', 'value': 'Semua'},
    {'label': 'Menunggu Verifikasi', 'value': 'menunggu verifikasi'},
    {'label': 'Menunggu Pembayaran', 'value': 'menunggu pembayaran'},
    {'label': 'Menunggu', 'value': 'menunggu'},
    {'label': 'Dalam Antrian', 'value': 'dalam antrian'},
    {'label': 'Dikerjakan', 'value': 'dikerjakan'},
    {'label': 'Verif Perubahan', 'value': 'verifikasi_perubahan'},
    {'label': 'Selesai', 'value': 'selesai'},
    {'label': 'Dibatalkan', 'value': 'dibatalkan'},
  ];

  static const Map<String, String> _statusLabel = {
    'menunggu':                  'Menunggu Antrian',
    'menunggu verifikasi':       'Menunggu Verif',
    'menunggu aproval pengguna': 'Menunggu Persetujuan',
    'dalam antrian':             'Dalam Antrian',
    'dikerjakan':                'Dikerjakan',
    'sedang dikerjakan':         'Dikerjakan',
    'verifikasi_perubahan':      'Verif Perubahan',
    'menunggu pembayaran':       'Menunggu Bayar',
    'pembayaran diverifikasi':   'Bayar Terverifikasi',
    'selesai':                   'Selesai',
    'dibatalkan':                'Dibatalkan',
  };

  Color _statusColor(String status) {
    switch (status) {
      case 'menunggu':                  return const Color(0xFFFF8C00);
      case 'menunggu verifikasi':       return const Color(0xFF9C27B0);
      case 'menunggu aproval pengguna': return const Color(0xFF9C27B0);
      case 'dalam antrian':             return const Color(0xFF1A73E8);
      case 'dikerjakan':                return const Color(0xFF00BCD4);
      case 'sedang dikerjakan':         return const Color(0xFF00BCD4);
      case 'verifikasi_perubahan':      return const Color(0xFF9C27B0);
      case 'menunggu pembayaran':       return const Color(0xFFFF5722);
      case 'pembayaran diverifikasi':   return const Color(0xFF4CAF50);
      case 'selesai':                   return Colors.grey;
      case 'dibatalkan':                return Colors.red;
      default:                          return Colors.grey;
    }
  }

  Future<void> _bukaWhatsapp(BuildContext context, String? noTelp) async {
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
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka WhatsApp')),
      );
    }
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });
    
    await Future.wait([
      _fetchTeknisiStatus(),
      _fetchAntrian(),
    ]);
    
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchAntrian() async {
    final TeknisiAntrianService service = TeknisiAntrianService();
    try {
      final List<Map<String, dynamic>> data = await service.getAntrian();
      if (mounted) {
        setState(() {
          _allAntrian = data;
          _totalAntrian = data.length;
          _totalRegular = data.where((e) {
            final t = (e['tipe_antrian'] ?? '').toString().toLowerCase().trim();
            return t == 'regular';
          }).length;
          _totalExpress = data.where((e) {
            final t = (e['tipe_antrian'] ?? '').toString().toLowerCase().trim();
            return t == 'express';
          }).length;
          
          _applyFilter();
        });
      }
    } catch (e) {
      debugPrint("Error fetching antrian: $e");
    }
  }

  void _applyFilter() {
    setState(() {
      _filteredAntrian = _allAntrian.where((trx) {
        if (_filterAntrian != 'Semua') {
          final status = (trx['status_servis'] ?? '').toString().toLowerCase().trim();
          if (status != _filterAntrian) return false;
        }
        if (_searchQuery.isNotEmpty) {
          final nama = (trx['pengguna']?['nama'] ?? '').toString().toLowerCase();
          final perangkat = (trx['perangkat']?['nama'] ?? '').toString().toLowerCase();
          final merk = (trx['perangkat']?['merk'] ?? '').toString().toLowerCase();
          final id = (trx['id_transaksi'] ?? '').toString().toLowerCase();
          final q = _searchQuery.toLowerCase();
          if (!nama.contains(q) && !perangkat.contains(q) &&
              !merk.contains(q) && !id.contains(q)) return false;
        }
        return true;
      }).toList();
    });
  }

  Future<void> _fetchTeknisiStatus() async {
    final userId = AuthService.currentUserProfile?['id_user'];
    if (userId != null) {
      final TeknisiService teknisiService = TeknisiService();
      final data = await teknisiService.getDetailTeknisi(userId.toString());
      if (mounted) {
        setState(() {
          if (data != null) {
            _teknisiData = data;
            if (data.containsKey('status_aktif')) {
              _isAktif = data['status_aktif'] == true;
            }
            final cabangData = data['_cabang'];
            if (cabangData != null && cabangData['nama_cabang'] != null) {
              _namaCabang = cabangData['nama_cabang'].toString();
            }
            final List<dynamic>? jamList = data['jam_operasional_list'];
            if (jamList != null && jamList.isNotEmpty) {
               final currentDayName = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'][DateTime.now().weekday - 1];
               dynamic todayJam;
               for (var element in jamList) {
                 if ((element['hari'] ?? '').toString().toLowerCase() == currentDayName.toLowerCase()) {
                   todayJam = element;
                   break;
                 }
               }
               
               if (todayJam != null) {
                  final bool isLibur = todayJam['is_libur'] == true;
                  if (isLibur) {
                     _jamOperasionalHariIni = "Tutup (Libur)";
                  } else {
                     final buka = todayJam['jam_buka']?.toString().substring(0, 5) ?? todayJam['buka']?.toString().substring(0, 5) ?? '08:00';
                     final tutup = todayJam['jam_tutup']?.toString().substring(0, 5) ?? todayJam['tutup']?.toString().substring(0, 5) ?? '17:00';
                     _jamOperasionalHariIni = "$buka - $tutup";
                  }
               } else {
                  _jamOperasionalHariIni = data['jam_operasional_formatted'] ?? "-";
               }
            } else {
              _jamOperasionalHariIni = data['jam_operasional_formatted'] ?? "-";
            }
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B), // Deep Blue Background
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFFFF8C00),
          backgroundColor: const Color(0xFF0A192F),
          onRefresh: _fetchData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. HEADER ROW (Logo & Notifikasi)
                _buildHeader(),
                const SizedBox(height: 24),

                // 2. RINGKASAN PEKERJAAN TEXT
                const Text(
                  "Dashboard Teknisi",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

                if (!_isLoading && !_isAktif)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withOpacity(0.15),
                      border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "Status Akun: NONAKTIF\nAnda tidak dapat mengambil atau memproses pesanan.",
                            style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (_isLoading)
                  Container(
                    margin: const EdgeInsets.only(bottom: 24),
                    height: 90,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E6AFB).withOpacity(0.05),
                      border: Border.all(color: const Color(0xFF1E6AFB).withOpacity(0.1)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Color(0xFF1E6AFB),
                          strokeWidth: 2.5,
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    margin: const EdgeInsets.only(bottom: 24),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E6AFB).withOpacity(0.1),
                      border: Border.all(color: const Color(0xFF1E6AFB).withOpacity(0.3)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E6AFB).withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.storefront_rounded, color: Color(0xFF1E6AFB), size: 24),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Cabang: $_namaCabang",
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.access_time_rounded, color: Color(0xFFFF8C00), size: 14),
                                  const SizedBox(width: 4),
                                  Text(
                                    "Hari ini: $_jamOperasionalHariIni",
                                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                // 3. GRID UTAMA STATISTIK RINGKASAN
                _buildStatsArea(),
                const SizedBox(height: 24),

                // PROFIL TEKNISI & PESANAN YANG DIAMBIL
                const Text(
                  "Profil Anda",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _buildProfilTeknisi(),
                const SizedBox(height: 24),
                
                const Text(
                  "Pesanan Sedang Dikerjakan",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _buildPesananDiambil(),
                const SizedBox(height: 24),

                // 4. DAFTAR TRANSAKSI (SEARCH & FILTER)
                const Text(
                  "Daftar Transaksi",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

                // Search Bar
                Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF101D35),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    onChanged: (val) {
                      _searchQuery = val;
                      _applyFilter();
                    },
                    decoration: InputDecoration(
                      hintText: 'Cari nama pelanggan, perangkat, ID...',
                      hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                      prefixIcon: const Icon(Icons.search, color: Colors.white38, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, color: Colors.white38, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                _searchQuery = '';
                                _applyFilter();
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: _filterOptions.map((option) {
                      final bool isActive = _filterAntrian == option['value'];
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: GestureDetector(
                          onTap: () {
                            _filterAntrian = option['value']!;
                            _applyFilter();
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: isActive ? const Color(0xFFFF8C00) : const Color(0xFF101D35),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isActive ? const Color(0xFFFF8C00) : Colors.white12,
                              ),
                            ),
                            child: Text(
                              option['label']!,
                              style: TextStyle(
                                color: isActive ? Colors.white : Colors.white54,
                                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),

                if (_filteredAntrian.isEmpty && !_isLoading)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.search_off, color: Colors.white24, size: 50),
                          SizedBox(height: 12),
                          Text(
                            "Tidak ada transaksi",
                            style: TextStyle(color: Colors.white54),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ..._filteredAntrian.asMap().entries.map((entry) => _buildAntrianCard(context, entry.value, entry.key)),
                
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }

  // --- WIDGET HEADER ---
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Placeholder Logo TeknisiKu kamu berbentuk huruf 'U' / 'L' modifikasi
        Row(
          children: [
            Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text(
                  "U",
                  style: TextStyle(
                    color: Color(0xFF020C1B),
                    fontSize: 22,
                  ),
                ),
              ),
            ),
          ],
        ),
        // Ikon Lonceng Notifikasi Aksen Orange
        Stack(
          children: [
            const Icon(Icons.notifications, color: Color(0xFFFF8C00), size: 28),
            Positioned(
              right: 3,
              top: 3,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
            )
          ],
        )
      ],
    );
  }

  // --- WIDGET STATISTICS AREA ---
  Widget _buildStatsArea() {
    return Column(
      children: [
        // Total Transaksi (Full width)
        SizedBox(
          width: double.infinity,
          child: _buildStatCard("$_totalAntrian", "Total Transaksi", const Color(0xFF1E6AFB)),
        ),
        const SizedBox(height: 14),
        // Regular & Express (Half width each)
        Row(
          children: [
            Expanded(
              child: _buildStatCard("$_totalRegular", "Regular", const Color(0xFF1A73E8)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _buildStatCard("$_totalExpress", "Express", const Color(0xFFFF8C00), isHighlight: true),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAntrianCard(BuildContext context, Map<String, dynamic> trx, int index) {
    final String idTransaksi = trx['id_transaksi']?.toString() ?? '';
    final String status = (trx['status_servis'] ?? '').toString().toLowerCase().trim();
    
    final String? trxTeknisi = trx['id_teknisi']?.toString();
    final bool belumDiterima = status == 'menunggu' &&
        (trxTeknisi == null || trxTeknisi.isEmpty || trxTeknisi == 'null');

    String labelStatus = _statusLabel[status] ?? status;
    Color warnaStatus = _statusColor(status);

    // Bedakan badge jika belum ada teknisi
    if (belumDiterima) {
      labelStatus = 'Menunggu Teknisi';
      warnaStatus = Colors.redAccent;
    }

    final String namaPelanggan = trx['pengguna']?['nama']?.toString() ?? 'Pelanggan';
    final String fotoProfil = trx['pengguna']?['gambar_profile']?.toString() ?? '';
    final String noTelpPelanggan = trx['pengguna']?['no_telp']?.toString() ?? '';
    final String namaPerangkat = trx['perangkat']?['nama']?.toString() ?? 'Perangkat';
    final String merkPerangkat = trx['perangkat']?['merk']?.toString() ?? '';
    final String modelPerangkat = trx['perangkat']?['model']?.toString() ?? '';
    final String tipeAntrian = (trx['tipe_antrian'] ?? 'regular').toString();
    final bool isExpress = tipeAntrian.toLowerCase() == 'express';
    final String nomorAntrian = '#A${index + 1}';

    String tanggalStr = '';
    final rawDate = trx['created_at']?.toString();
    if (rawDate != null) {
      try {
        final dt = DateTime.parse(rawDate).toLocal();
        final bulan = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
                        'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
        tanggalStr = '${dt.day} ${bulan[dt.month]} ${dt.year}  '
            '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      } catch (_) {}
    }

    final String perangkatLengkap =
        [merkPerangkat, modelPerangkat].where((s) => s.isNotEmpty).join(' ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TeknisiTransaksiPage(idTransaksi: idTransaksi),
              ),
            );
            _fetchData();
          },
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0D1F3C),
              borderRadius: BorderRadius.circular(14),
              border: belumDiterima
                  ? Border.all(color: const Color(0xFFFF8C00), width: 1.5)
                  : Border.all(color: Colors.white.withOpacity(0.07)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Baris atas: foto profil + nama + tombol chat WA + nomor antrian
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.white12,
                      backgroundImage:
                          fotoProfil.isNotEmpty ? NetworkImage(fotoProfil) : null,
                      child: fotoProfil.isEmpty
                          ? const Icon(Icons.person, color: Colors.white54, size: 24)
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            namaPelanggan,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15),
                          ),
                          if (tanggalStr.isNotEmpty)
                            Text(tanggalStr,
                                style: const TextStyle(
                                    color: Colors.white38, fontSize: 11)),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.tag, size: 10, color: Color(0xFFFF8C00)),
                                const SizedBox(width: 2),
                                Text(
                                  idTransaksi.isNotEmpty 
                                      ? (idTransaksi.length > 8 ? idTransaksi.substring(0, 8).toUpperCase() : idTransaksi.toUpperCase()) 
                                      : 'A${index + 1}',
                                  style: const TextStyle(
                                    color: Color(0xFFFF8C00),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => _bukaWhatsapp(context, noTelpPelanggan),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: const Color(0xFF25D366).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: const Color(0xFF25D366).withOpacity(0.4)),
                        ),
                        child: const Icon(Icons.chat_outlined,
                            color: Color(0xFF25D366), size: 17),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),
                Container(height: 1, color: Colors.white.withOpacity(0.06)),
                const SizedBox(height: 10),

                // Jenis Perangkat + badge status
                Row(
                  children: [
                    const Text('Jenis Perangkat',
                        style: TextStyle(color: Colors.white38, fontSize: 11)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: warnaStatus.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: warnaStatus.withOpacity(0.5)),
                      ),
                      child: Text(
                        labelStatus,
                        style: TextStyle(
                            color: warnaStatus,
                            fontSize: 11,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  perangkatLengkap.isNotEmpty ? perangkatLengkap : namaPerangkat,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                ),

                const SizedBox(height: 8),

                // Jenis Layanan + tombol Detail
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Jenis Layanan',
                              style: TextStyle(color: Colors.white38, fontSize: 11)),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isExpress
                                      ? const Color(0xFFFF5722).withOpacity(0.15)
                                      : const Color(0xFF1A73E8).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: isExpress
                                        ? const Color(0xFFFF5722).withOpacity(0.6)
                                        : const Color(0xFF1A73E8).withOpacity(0.6),
                                  ),
                                ),
                                child: Text(
                                  isExpress ? '⚡ Express  < 1 Hari' : 'Regular  1-2 Hari',
                                  style: TextStyle(
                                    color: isExpress
                                        ? const Color(0xFFFF5722)
                                        : const Color(0xFF1A73E8),
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (belumDiterima) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF8C00).withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color: const Color(0xFFFF8C00).withOpacity(0.5)),
                                  ),
                                  child: const Text(
                                    'BARU',
                                    style: TextStyle(
                                        color: Color(0xFFFF8C00),
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                TeknisiTransaksiPage(idTransaksi: idTransaksi),
                          ),
                        );
                        _fetchData();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: const Text(
                          'Detail',
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String count, String label, Color accentColor, {bool isHighlight = false}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isHighlight ? accentColor : const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isHighlight ? accentColor : Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            count,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isHighlight ? Colors.white : accentColor.withValues(alpha: 0.8),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGET PROFIL TEKNISI ---
  Widget _buildProfilTeknisi() {
    if (_teknisiData == null) return const SizedBox.shrink();

    final pengguna = _teknisiData?['_pengguna'] ?? {};
    final nama = pengguna['nama']?.toString() ?? 'Teknisi';
    final foto = pengguna['gambar_profile']?.toString() ?? '';
    final spesialisasi = _teknisiData?['spesialisasi']?.toString() ?? 'Teknisi Umum';
    final totalOrder = _teknisiData?['jumlah_order_selesai']?.toString() ?? '0';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white12,
            backgroundImage: foto.isNotEmpty ? NetworkImage(foto) : null,
            child: foto.isEmpty
                ? Text(
                    nama.isNotEmpty ? nama[0].toUpperCase() : '?',
                    style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                  )
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nama,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  spesialisasi,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.green, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      "$totalOrder Selesai",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGET PESANAN YANG DIAMBIL ---
  Widget _buildPesananDiambil() {
    if (_teknisiData == null) return const SizedBox.shrink();
    
    final idTeknisi = _teknisiData?['id_teknisi']?.toString();
    final idUser = _teknisiData?['id_user']?.toString();
    
    final pesanan = _allAntrian.where((trx) {
      final trxTeknisi = trx['id_teknisi']?.toString();
      final status = (trx['status_servis'] ?? '').toString().toLowerCase().trim();
      
      if (trxTeknisi == null || trxTeknisi.isEmpty || trxTeknisi == 'null') return false;
      if (trxTeknisi != idTeknisi && trxTeknisi != idUser) return false;
      if (status == 'selesai' || status == 'dibatalkan') return false;
      
      return true;
    }).toList();

    if (pesanan.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10),
        ),
        child: const Center(
          child: Text(
            "Belum ada pesanan yang sedang Anda kerjakan.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54, fontSize: 13),
          ),
        ),
      );
    }

    return Column(
      children: pesanan.asMap().entries.map((entry) => _buildAntrianCard(context, entry.value, entry.key)).toList(),
    );
  }
}