import 'package:flutter/material.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/jasa_service.dart';
import 'package:teknisiku/service/cabangdetail_service.dart';
import 'edit_jasa_page.dart';
import 'transaksi_detail_page.dart'; // Pastikan file ini sudah dibuat sesuai panduan sebelumnya

class JasaPageDetail extends StatefulWidget {
  final Map<String, dynamic> jasaData;
  final List<String> semuaIdCabang;

  const JasaPageDetail({
    super.key,
    required this.jasaData,
    required this.semuaIdCabang,
  });

  @override
  State<JasaPageDetail> createState() => _JasaPageDetailState();
}

class _JasaPageDetailState extends State<JasaPageDetail> {
  final JasaService _jasaService = JasaService();
  final CabangDetailService _cabangDetailService = CabangDetailService();
  
  Map<String, dynamic>? _detailData;
  List<Map<String, dynamic>> _riwayatList = []; 
  
  bool _isLoading = true;
  bool _isStatusAktif = false;
  bool _updatingStatus = false;
  
  final List<String> _gambarList = [];
  int _currentGambarIndex = 0;

  bool get _isReadOnly {
    final role = (AuthService.currentUserProfile?['role'] ?? 'user').toString().toLowerCase();
    return role == 'teknisi';
  }

  @override
  void initState() {
    super.initState();
    final String statusStr = (widget.jasaData['status_jasa'] ?? '').toString().toLowerCase();
    _isStatusAktif = statusStr == 'aktif' || statusStr == 'rekomendasi';

    final String? mainImg = widget.jasaData['gambar'] ?? widget.jasaData['gambar_jasa'];
    if (mainImg != null && mainImg.isNotEmpty) {
      _gambarList.add(mainImg);
    }

    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    final String idJasaUtama = (widget.jasaData['id_katalog_jasa'] ?? widget.jasaData['id_jasa'] ?? widget.jasaData['id'] ?? '').toString();
    final String namaLayananSearch = (widget.jasaData['nama_layanan'] ?? '').toString().trim().toLowerCase();
    
    try {
      final mainData = await _jasaService.getDetailKatalogJasa(idJasaUtama);
      List<Map<String, dynamic>> allRiwayat = [];
      Set<String> processedIds = {}; 

      void addRiwayat(List<dynamic> listData) {
        for (var t in listData) {
          if (t is Map) {
            final String trxId = t['id_transaksi']?.toString() ?? t['id']?.toString() ?? t['transaksi_id']?.toString() ?? t.hashCode.toString();
            if (!processedIds.contains(trxId)) {
              final Map<String, dynamic> item = Map<String, dynamic>.from(t);
              if (item['id_transaksi'] == null) {
                item['id_transaksi'] = t['id'] ?? t['transaksi_id'];
              }
              allRiwayat.add(item);
              processedIds.add(trxId);
            }
          }
        }
      }

      if (mainData != null && mainData['transaksi'] is List) {
        addRiwayat(mainData['transaksi']);
      }

      try {
        final semuaJasa = await _jasaService.getKatalogJasa();
        for (var j in semuaJasa) {
          final name = (j['nama_layanan'] ?? '').toString().trim().toLowerCase();
          final idCabang = (j['id_cabang'] ?? j['cabang_id'] ?? '').toString();
          final String idJ = (j['id_katalog_jasa'] ?? j['id_jasa'] ?? j['id'] ?? '').toString();

          if (name == namaLayananSearch && widget.semuaIdCabang.contains(idCabang) && idJ != idJasaUtama && idJ.isNotEmpty) {
            final otherData = await _jasaService.getDetailKatalogJasa(idJ);
            if (otherData != null && otherData['transaksi'] is List) {
              addRiwayat(otherData['transaksi']);
            }
          }
        }
      } catch (_) {}

      for (String idCabang in widget.semuaIdCabang) {
        try {
          final detailCabang = await _cabangDetailService.getDetailCabang(idCabang);
          if (detailCabang != null && detailCabang['reviews'] is List) {
            for (var r in (detailCabang['reviews'] as List)) {
              if (r is Map) {
                final layananField = r['layanan'];
                bool match = false;
                if (layananField is List) {
                  match = layananField.any((l) => l.toString().trim().toLowerCase() == namaLayananSearch);
                } else if (layananField is String) {
                  match = layananField.trim().toLowerCase() == namaLayananSearch;
                }

                if (match) {
                  final String trxId = r['id_transaksi']?.toString() ?? r['id']?.toString() ?? r['transaksi_id']?.toString() ?? r.hashCode.toString();
                  if (!processedIds.contains(trxId)) {
                    allRiwayat.add({
                      'id_transaksi': r['id_transaksi'] ?? r['id'] ?? r['transaksi_id'], // Memastikan ID transaksi ada untuk di-passing
                      'status_servis': 'Selesai',
                      'tanggal': r['created_at'],
                      'nama_user': r['user'],
                      'gambar_profile': r['gambar_profile'],
                      'skor_review': r['skor_review'],
                      'komentar_review': r['comment'],
                      'gambar_review': r['gambar_review'],
                    });
                    processedIds.add(trxId);
                  }
                }
              }
            }
          }
        } catch (_) {}
      }

      if (!mounted) return;

      setState(() {
        _detailData = mainData;
        _riwayatList = allRiwayat; 

        if (mainData != null && mainData['sub_gambar'] is List) {
          for (var img in (mainData['sub_gambar'] as List)) {
            final String imgStr = img.toString();
            if (imgStr.isNotEmpty && !_gambarList.contains(imgStr)) {
              _gambarList.add(imgStr);
            }
          }
        }
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleStatus(bool val) async {
    if (_isReadOnly) return; 
    
    final String idJasa = (widget.jasaData['id_katalog_jasa'] ?? widget.jasaData['id_jasa'] ?? widget.jasaData['id'] ?? '').toString();
    final String namaLayanan = widget.jasaData['nama_layanan'] ?? 'Layanan';

    setState(() => _updatingStatus = true);

    final success = await _jasaService.updateStatusJasaSemuaCabang(
      idKatalogJasaUtama: idJasa,
      idCabangList: widget.semuaIdCabang,
      namaLayanan: namaLayanan,
      status: val,
    );

    if (!mounted) return;

    setState(() {
      _updatingStatus = false;
      if (success) _isStatusAktif = val;
    });

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(success ? "Status berhasil diubah" : "Gagal mengubah status"),
      backgroundColor: success ? Colors.green : Colors.redAccent,
    ));
  }

  Future<void> _confirmDelete() async {
    final String namaLayanan = widget.jasaData['nama_layanan'] ?? 'Tanpa Nama';
    final String idJasa = (widget.jasaData['id_katalog_jasa'] ?? widget.jasaData['id_jasa'] ?? widget.jasaData['id'] ?? '').toString();

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        title: const Text("Hapus Jasa", style: TextStyle(color: Colors.white)),
        content: Text('Hapus "$namaLayanan" dari SEMUA cabang?', style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text("Batal", style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text("Hapus Semua", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (!mounted) return;
      setState(() => _isLoading = true);

      final success = await _jasaService.deleteKatalogJasaSemuaCabang(
        idKatalogJasaUtama: idJasa,
        idCabangList: widget.semuaIdCabang,
        namaLayanan: namaLayanan,
      );

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Jasa berhasil dihapus"), backgroundColor: Colors.green));
        Navigator.pop(context, true);
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal menghapus jasa."), backgroundColor: Colors.redAccent));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color mainBg = Color(0xFF020C1B);
    const Color cardBg = Color(0xFF0A192F);
    const Color accentColor = Color(0xFFFF8C00);

    final String namaLayanan = widget.jasaData['nama_layanan'] ?? 'Tanpa Nama';
    final String hargaStr = _formatHarga(widget.jasaData['estimasi_harga'] ?? widget.jasaData['harga']);
    final String deskripsi = widget.jasaData['deskripsi'] ?? 'Tidak ada deskripsi layanan.';
    final String garansi = widget.jasaData['garansi'] ?? '-';
    final String createdAt = _formatTanggal(widget.jasaData['created_at']?.toString());

    int totalReview = 0;
    double sumRating = 0;
    
    // Hanya memfilter item yang memiliki skor review untuk ditampilkan di list
    final List<Map<String, dynamic>> _onlyReviews = _riwayatList.where((r) {
      final skor = int.tryParse(r['skor_review']?.toString() ?? '0') ?? 0;
      return skor > 0;
    }).toList();

    for (var r in _onlyReviews) {
      final skor = int.tryParse(r['skor_review']?.toString() ?? '0') ?? 0;
      totalReview++;
      sumRating += skor;
    }
    double avgRating = totalReview > 0 ? sumRating / totalReview : 0.0;

    return Scaffold(
      backgroundColor: mainBg,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: accentColor))
          : Stack(
              children: [
                SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildCarousel(),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _buildBadge(
                                  _isStatusAktif ? 'Aktif' : 'Nonaktif',
                                  _isStatusAktif ? Colors.green : Colors.grey,
                                  isSolid: true,
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            Text(namaLayanan, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),

                            Row(
                              children: [
                                const Icon(Icons.calendar_today, color: Colors.white54, size: 14),
                                const SizedBox(width: 8),
                                Text(createdAt, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              ],
                            ),
                            const SizedBox(height: 12),

                            Text('Rp $hargaStr', style: const TextStyle(color: accentColor, fontSize: 28, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 16),

                            Text(deskripsi, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5)),
                            const SizedBox(height: 24),

                            Row(
                              children: [
                                Expanded(child: _buildInfoCard(title: 'Status Layanan', content: _isStatusAktif ? 'Aktif' : 'Nonaktif', color: cardBg)),
                                const SizedBox(width: 12),
                                Expanded(child: _buildInfoCard(title: 'Garansi Layanan', content: garansi, color: accentColor, icon: Icons.verified_user)),
                              ],
                            ),
                            const SizedBox(height: 24),

                            if (!_isReadOnly) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(12)),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text('Status Jasa (Semua Cabang)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 4),
                                          Text(
                                            _isStatusAktif ? 'Jasa tersedia untuk dipesan' : 'Jasa tidak tersedia sementara',
                                            style: TextStyle(color: _isStatusAktif ? Colors.greenAccent : Colors.white38, fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                    _updatingStatus
                                        ? const Padding(padding: EdgeInsets.only(right: 12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: accentColor, strokeWidth: 2)))
                                        : Switch(value: _isStatusAktif, onChanged: _toggleStatus, activeThumbColor: accentColor),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 32),
                            ],

                            // ── Header Ulasan Layanan ──
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Ulasan', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                Row(
                                  children: [
                                    const Icon(Icons.star_rounded, color: accentColor, size: 18),
                                    const SizedBox(width: 4),
                                    Text(avgRating.toStringAsFixed(1), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                                    const SizedBox(width: 4),
                                    Text('($totalReview)', style: const TextStyle(color: Colors.white38, fontSize: 12)),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            if (_onlyReviews.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(12)),
                                child: const Center(child: Text('Belum ada ulasan untuk jasa ini', style: TextStyle(color: Colors.white38))),
                              )
                            else
                              ..._onlyReviews.map((r) => _buildReviewCard(r)),

                            const SizedBox(height: 100),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                _buildTopBar(context),
              ],
            ),
    );
  }

  Widget _buildReviewCard(Map<String, dynamic> t) {
    final namaUser = t['nama_user'] ?? t['user'] ?? 'Pengguna';
    final fotoUser = t['gambar_profile']?.toString() ?? '';
    final skor = int.tryParse(t['skor_review']?.toString() ?? '0') ?? 0;
    final komentar = t['komentar_review']?.toString() ?? t['comment']?.toString() ?? '';
    final gambarReview = t['gambar_review']?.toString() ?? '';
    final String idTransaksi = (t['id_transaksi'] ?? t['id'] ?? t['transaksi_id'] ?? '').toString();

    return GestureDetector(
      onTap: () {
        if (idTransaksi.isNotEmpty) {
          // Navigasi ke halaman detail transaksi dengan membawa data transaksi parent
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => TransaksiDetailPage(transaksi: t),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("ID Transaksi tidak ditemukan")),
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white12, width: 0.5), // Beri border tipis agar terlihat bisa diklik
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.black45,
                  backgroundImage: fotoUser.isNotEmpty ? NetworkImage(fotoUser) : null,
                  child: fotoUser.isEmpty ? const Icon(Icons.person, color: Colors.white38, size: 20) : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    namaUser,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(5, (i) {
                    return Icon(
                      i < skor ? Icons.star : Icons.star_border,
                      color: const Color(0xFFFF8C00),
                      size: 16,
                    );
                  }),
                ),
              ],
            ),
            if (komentar.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                komentar,
                style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
              ),
            ],
            if (gambarReview.isNotEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  gambarReview,
                  height: 100,
                  width: 100,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ],
            if (idTransaksi.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(color: Colors.white12, height: 1),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Riwayat Transaksi',
                    style: TextStyle(
                      color: Colors.white38,
                      fontSize: 12,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Text(
                        'Lihat Transaksi',
                        style: TextStyle(
                          color: Color(0xFFFF8C00),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_ios,
                        color: Color(0xFFFF8C00),
                        size: 10,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);
    const Color cardBg = Color(0xFF0A192F);
    const Color accentColor = Color(0xFFFF8C00);

    return Positioned(
      top: 0, left: 0, right: 0,
      child: Container(
        padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 10, bottom: 20, left: 16, right: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [primaryBg.withOpacity(0.95), primaryBg.withOpacity(0.7), Colors.transparent],
            stops: const [0.0, 0.6, 1.0],
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            CircleAvatar(
              backgroundColor: Colors.black45,
              child: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
            ),
            const Text('Detail Jasa', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
            _isReadOnly
                ? const SizedBox(width: 40)
                : CircleAvatar(
                    backgroundColor: Colors.black45,
                    child: PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.white),
                      color: cardBg,
                      elevation: 4,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      onSelected: (value) async {
                        if (value == 'edit') {
                          final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => EditJasaPage(jasaData: widget.jasaData, semuaIdCabang: widget.semuaIdCabang)));
                          if (result == true && mounted) _fetchDetail();
                        } else if (value == 'hapus') {
                          await _confirmDelete();
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, color: accentColor, size: 18), SizedBox(width: 8), Text('Edit Semua', style: TextStyle(color: Colors.white))])),
                        const PopupMenuItem(value: 'hapus', child: Row(children: [Icon(Icons.delete_forever, color: Colors.redAccent, size: 18), SizedBox(width: 8), Text('Hapus Semua', style: TextStyle(color: Colors.white))])),
                      ],
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildCarousel() {
    if (_gambarList.isEmpty) {
      return Container(height: 350, width: double.infinity, color: const Color(0xFF0A192F), child: const Icon(Icons.build_circle_outlined, color: Colors.white24, size: 80));
    }
    return Stack(
      children: [
        SizedBox(
          height: 350,
          child: PageView.builder(
            itemCount: _gambarList.length,
            onPageChanged: (index) => setState(() => _currentGambarIndex = index),
            itemBuilder: (context, index) {
              return Container(
                width: double.infinity,
                decoration: BoxDecoration(color: const Color(0xFF0A192F), image: DecorationImage(image: NetworkImage(_gambarList[index]), fit: BoxFit.cover, onError: (_, __) {})),
              );
            },
          ),
        ),
        Positioned(
          bottom: 16, right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: Colors.black.withOpacity(0.6), borderRadius: BorderRadius.circular(20)),
            child: Text('${_currentGambarIndex + 1} / ${_gambarList.length}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ),
        if (_gambarList.length > 1)
          Positioned(
            bottom: 16, left: 0, right: 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _gambarList.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200), margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _currentGambarIndex == i ? 20 : 8, height: 8,
                  decoration: BoxDecoration(color: _currentGambarIndex == i ? const Color(0xFFFF8C00) : Colors.white38, borderRadius: BorderRadius.circular(4)),
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _formatHarga(dynamic value) {
    if (value == null) return '0';
    String valStr = value.toString().replaceAll(RegExp(r'\D'), '');
    if (valStr.isEmpty) return '0';
    final parsed = int.tryParse(valStr);
    if (parsed == null) return valStr;
    String str = parsed.toString();
    String result = '';
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      result = str[i] + result;
      count++;
      if (count % 3 == 0 && i != 0) result = '.$result';
    }
    return result;
  }

  String _formatTanggal(String? value) {
    if (value == null || value.isEmpty || value == 'null') return '-';
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    const months = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Widget _buildBadge(String text, Color color, {bool isSolid = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: isSolid ? color : Colors.transparent, border: isSolid ? null : Border.all(color: color), borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(color: isSolid ? Colors.white : color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildInfoCard({required String title, required String content, required Color color, IconData? icon}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: Icon(icon, color: color, size: 20)),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: const TextStyle(color: Colors.white70, fontSize: 9)),
                Text(content, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold), maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}