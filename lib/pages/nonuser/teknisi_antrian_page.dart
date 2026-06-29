import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:teknisiku/service/teknisi_antrian_service.dart';
import 'package:teknisiku/pages/nonuser/teknisi_transaksi.dart';

class TeknisiAntrianPage extends StatefulWidget {
  const TeknisiAntrianPage({super.key});

  @override
  State<TeknisiAntrianPage> createState() => _TeknisiAntrianPageState();
}

class _TeknisiAntrianPageState extends State<TeknisiAntrianPage> {
  final TeknisiAntrianService _service = TeknisiAntrianService();

  late Future<List<Map<String, dynamic>>> _antrianFuture;
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _filterAntrian = 'semua';
  String _filterStatus = 'semua';

  // ── Key harus EXACT match dengan nilai status_servis di database/backend
  // Sesuaikan dengan nilai yang benar-benar dikirim backend di field status_servis
  static const Map<String, String> _statusLabel = {
    'menunggu':                   'Menunggu Antrian',
    'menunggu verifikasi':        'Menunggu Persetujuan', // sesuaikan typo ini dgn DB
    'dalam antrian':              'Dalam Antrian',
    'dikerjakan':                 'Dikerjakan',           // DIPERBAIKI: was 'sedang dikerjakan'
    'menunggu pembayaran':        'Menunggu Bayar',
    'pembayaran diverifikasi':    'Bayar Terverifikasi',
    'selesai':                    'Selesai',
    'dibatalkan':                 'Dibatalkan',
  };

  // Status yang membutuhkan include_all=true dari backend
  // (status yang di-exclude backend secara default)
  static const Set<String> _statusMembutuhkanIncludeAll = {
    'selesai',
    'dibatalkan',
    'menunggu pembayaran',
    'pembayaran diverifikasi',
  };

  @override
  void initState() {
    super.initState();
    _loadAntrian();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Selalu include_all=true agar semua data tersedia untuk filter lokal.
  // Filter status dilakukan di client, bukan di backend.
  bool get _needIncludeAll => true;

  void _loadAntrian() {
    setState(() {
      _antrianFuture = _service.getAntrian(includeAll: true);
    });
  }

  void _onStatusFilterChanged(String value) {
    setState(() => _filterStatus = value);
    // Tidak perlu reload karena kita selalu fetch include_all=true
  }

  // Normalisasi status dari backend agar konsisten sebelum dibandingkan
  String _normalizeStatus(String raw) {
    return raw.toLowerCase().trim();
  }

  List<Map<String, dynamic>> _applyFilter(List<Map<String, dynamic>> data) {
    return data.where((trx) {
      // Filter tipe antrian
      if (_filterAntrian != 'semua') {
        final tipe = (trx['tipe_antrian'] ?? '').toString().toLowerCase().trim();
        if (tipe != _filterAntrian) return false;
      }

      // Filter status
      if (_filterStatus != 'semua') {
        final status = _normalizeStatus(
          (trx['status_servis'] ?? '').toString(),
        );
        final filterKey = _normalizeStatus(_filterStatus);
        if (status != filterKey) return false;
      }

      // Filter pencarian
      if (_searchQuery.isNotEmpty) {
        final nama =
            (trx['pengguna']?['nama'] ?? '').toString().toLowerCase();
        final perangkat =
            (trx['perangkat']?['nama'] ?? '').toString().toLowerCase();
        final merk =
            (trx['perangkat']?['merk'] ?? '').toString().toLowerCase();
        final id = (trx['id_transaksi'] ?? '').toString().toLowerCase();
        final q = _searchQuery.toLowerCase();
        if (!nama.contains(q) &&
            !perangkat.contains(q) &&
            !merk.contains(q) &&
            !id.contains(q)) return false;
      }

      return true;
    }).toList();
  }

  Color _statusColor(String status) {
    switch (_normalizeStatus(status)) {
      case 'menunggu':
        return const Color(0xFFFF8C00);
      case 'menunggu verifikasi':
        return const Color(0xFF9C27B0);
      case 'dalam antrian':
        return const Color(0xFF1A73E8);
      case 'dikerjakan': // DIPERBAIKI: was 'sedang dikerjakan'
        return const Color(0xFF00BCD4);
      case 'menunggu pembayaran':
        return const Color(0xFFFF5722);
      case 'pembayaran diverifikasi':
        return const Color(0xFF4CAF50);
      case 'selesai':
        return Colors.grey;
      case 'dibatalkan':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // Label tampilan: fallback ke raw status jika tidak ada di map
  String _getLabelStatus(String rawStatus) {
    final normalized = _normalizeStatus(rawStatus);
    return _statusLabel[normalized] ?? rawStatus;
  }

  Future<void> _bukaWhatsapp(BuildContext context, String? noTelp) async {
    if (noTelp == null || noTelp.trim().isEmpty || noTelp.trim() == '-') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Nomor telepon pelanggan tidak tersedia')),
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        title: const Text(
          'Antrian Servis',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF020C1B),
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadAntrian,
          ),
        ],
      ),
      body: Column(
        children: [
          // ── SearchBar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFF101D35),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: 'Cari nama pelanggan, perangkat, ID...',
                  hintStyle:
                      const TextStyle(color: Colors.white38, fontSize: 13),
                  prefixIcon: const Icon(Icons.search,
                      color: Colors.white38, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear,
                              color: Colors.white38, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ),

          // ── Filter Chip: Tipe Antrian
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(children: [
              _buildFilterChip('Semua', 'semua'),
              const SizedBox(width: 8),
              _buildFilterChip('Regular', 'regular'),
              const SizedBox(width: 8),
              _buildFilterChip('Express', 'express'),
            ]),
          ),

          // ── Filter Chip: Status Servis
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 0, 4),
            child: SizedBox(
              height: 32,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  _buildStatusChip('Semua Status', 'semua'),
                  const SizedBox(width: 8),
                  ..._statusLabel.entries.expand(
                    (e) => [
                      _buildStatusChip(e.value, e.key),
                      const SizedBox(width: 8),
                    ],
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),

          // ── List
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _antrianFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFFFF8C00)),
                  );
                }

                if (snapshot.hasError ||
                    !snapshot.hasData ||
                    snapshot.data!.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.inbox_outlined,
                            color: Colors.white24, size: 60),
                        SizedBox(height: 12),
                        Text('Tidak ada antrian saat ini',
                            style: TextStyle(
                                color: Colors.white38, fontSize: 14)),
                      ],
                    ),
                  );
                }

                final filtered = _applyFilter(snapshot.data!);

                if (filtered.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search_off,
                            color: Colors.white24, size: 50),
                        SizedBox(height: 12),
                        Text('Tidak ada hasil yang cocok',
                            style: TextStyle(
                                color: Colors.white38, fontSize: 14)),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  color: const Color(0xFFFF8C00),
                  backgroundColor: const Color(0xFF101D35),
                  onRefresh: () async => _loadAntrian(),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filtered.length,
                    physics: const BouncingScrollPhysics(),
                    itemBuilder: (context, index) =>
                        _buildAntrianCard(context, filtered[index], index),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAntrianCard(
      BuildContext context, Map<String, dynamic> trx, int index) {
    final String idTransaksi = trx['id_transaksi']?.toString() ?? '';
    final String statusRaw =
        (trx['status_servis'] ?? '').toString().toLowerCase().trim();
    final String labelStatus = _getLabelStatus(statusRaw);
    final Color warnaStatus = _statusColor(statusRaw);

    final String namaPelanggan =
        trx['pengguna']?['nama']?.toString() ?? 'Pelanggan';
    final String fotoProfil =
        trx['pengguna']?['gambar_profile']?.toString() ?? '';
    final String noTelpPelanggan =
        trx['pengguna']?['no_telp']?.toString() ?? '';
    final String namaPerangkat =
        trx['perangkat']?['nama']?.toString() ?? 'Perangkat';
    final String merkPerangkat =
        trx['perangkat']?['merk']?.toString() ?? '';
    final String modelPerangkat =
        trx['perangkat']?['model']?.toString() ?? '';
    final String tipeAntrian =
        (trx['tipe_antrian'] ?? 'regular').toString();
    final bool isExpress = tipeAntrian.toLowerCase() == 'express';
    final String nomorAntrian = '#A${index + 1}';

    final String? trxTeknisi = trx['id_teknisi']?.toString();
    final bool belumDiterima = statusRaw == 'menunggu' &&
        (trxTeknisi == null ||
            trxTeknisi.isEmpty ||
            trxTeknisi == 'null');

    String tanggalStr = '';
    final rawDate = trx['created_at']?.toString();
    if (rawDate != null) {
      try {
        final dt = DateTime.parse(rawDate).toLocal();
        final bulan = [
          '',
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'Mei',
          'Jun',
          'Jul',
          'Agu',
          'Sep',
          'Okt',
          'Nov',
          'Des'
        ];
        tanggalStr =
            '${dt.day} ${bulan[dt.month]} ${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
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
                builder: (_) =>
                    TeknisiTransaksiPage(idTransaksi: idTransaksi),
              ),
            );
            _loadAntrian();
          },
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0D1F3C),
              borderRadius: BorderRadius.circular(14),
              border: belumDiterima
                  ? Border.all(
                      color: const Color(0xFFFF8C00), width: 1.5)
                  : Border.all(
                      color: Colors.white.withOpacity(0.07)),
            ),
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.white12,
                      backgroundImage: fotoProfil.isNotEmpty
                          ? NetworkImage(fotoProfil)
                          : null,
                      child: fotoProfil.isEmpty
                          ? Text(
                              namaPelanggan.isNotEmpty
                                  ? namaPelanggan[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16),
                            )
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
                                    color: Colors.white38,
                                    fontSize: 11)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () =>
                          _bukaWhatsapp(context, noTelpPelanggan),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: const Color(0xFF25D366).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color:
                                  const Color(0xFF25D366).withOpacity(0.4)),
                        ),
                        child: const Icon(Icons.chat_outlined,
                            color: Color(0xFF25D366), size: 17),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      nomorAntrian,
                      style: const TextStyle(
                          color: Color(0xFFFF8C00),
                          fontWeight: FontWeight.bold,
                          fontSize: 15),
                    ),
                  ],
                ),

                const SizedBox(height: 10),
                Container(
                    height: 1,
                    color: Colors.white.withOpacity(0.06)),
                const SizedBox(height: 10),

                Row(
                  children: [
                    const Text('Jenis Perangkat',
                        style: TextStyle(
                            color: Colors.white38, fontSize: 11)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: warnaStatus.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: warnaStatus.withOpacity(0.5)),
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
                  perangkatLengkap.isNotEmpty
                      ? perangkatLengkap
                      : namaPerangkat,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15),
                ),

                const SizedBox(height: 8),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Jenis Layanan',
                              style: TextStyle(
                                  color: Colors.white38, fontSize: 11)),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isExpress
                                      ? const Color(0xFFFF5722)
                                          .withOpacity(0.15)
                                      : const Color(0xFF1A73E8)
                                          .withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: isExpress
                                        ? const Color(0xFFFF5722)
                                            .withOpacity(0.6)
                                        : const Color(0xFF1A73E8)
                                            .withOpacity(0.6),
                                  ),
                                ),
                                child: Text(
                                  isExpress
                                      ? '⚡ Express  < 1 Hari'
                                      : 'Regular  1-2 Hari',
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
                                    color: const Color(0xFFFF8C00)
                                        .withOpacity(0.15),
                                    borderRadius:
                                        BorderRadius.circular(6),
                                    border: Border.all(
                                        color: const Color(0xFFFF8C00)
                                            .withOpacity(0.5)),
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
                            builder: (_) => TeknisiTransaksiPage(
                                idTransaksi: idTransaksi),
                          ),
                        );
                        _loadAntrian();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border:
                              Border.all(color: Colors.white24),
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

  Widget _buildFilterChip(String label, String value) {
    final bool active = _filterAntrian == value;
    return GestureDetector(
      onTap: () => setState(() => _filterAntrian = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color:
              active ? const Color(0xFFFF8C00) : const Color(0xFF101D35),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active
                ? const Color(0xFFFF8C00)
                : Colors.white12,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : Colors.white54,
            fontWeight:
                active ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String label, String value) {
    final bool active = _filterStatus == value;
    final Color warna = value == 'semua'
        ? const Color(0xFFFF8C00)
        : _statusColor(value);
    return GestureDetector(
      onTap: () => _onStatusFilterChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? warna.withOpacity(0.18)
              : const Color(0xFF101D35),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color:
                active ? warna.withOpacity(0.7) : Colors.white12,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? warna : Colors.white54,
            fontWeight:
                active ? FontWeight.bold : FontWeight.normal,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}