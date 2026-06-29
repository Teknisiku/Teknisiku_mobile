import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:teknisiku/pages/nonuser/edit_jasa_page.dart';
import 'package:teknisiku/service/jasa_service.dart';
import 'tambah_jasa_page.dart';
import 'jasa_page_detail.dart';

class JasaPage extends StatefulWidget {
  const JasaPage({super.key});

  @override
  State<JasaPage> createState() => _JasaPageState();
}

class _JasaPageState extends State<JasaPage> {
  final JasaService _jasaService = JasaService();
  final TextEditingController _searchController = TextEditingController();
  
  List<Map<String, dynamic>> _cabangList = [];
  List<dynamic> _jasaList = [];
  List<dynamic> _filteredJasaList = [];
  
  bool _loadingCabang = true;
  bool _loadingJasa = false;

  // Getter SEMUA ID CABANG
  List<String> get _semuaIdCabang => _cabangList
      .map((c) => (c['id_cabang'] ?? c['id'] ?? '').toString().replaceAll('"', '').trim())
      .where((id) => id.isNotEmpty && id != 'null')
      .toList();

  @override
  void initState() {
    super.initState();
    _loadInitialCabang();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialCabang() async {
    try {
      final data = await _jasaService.getCabangOwner();
      if (!mounted) return;
      
      setState(() {
        _cabangList = data;
        _loadingCabang = false;
      });
      _loadJasa();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingCabang = false);
    }
  }

  Future<void> _loadJasa() async {
    if (!mounted) return;
    setState(() => _loadingJasa = true);

    try {
      final data = await _jasaService.getKatalogJasa();
      if (!mounted) return;
      
      final List<String> listCabangOwner = _semuaIdCabang;

      setState(() {
        // Filter jasa yang termasuk dalam cabang owner
        final allMyJasa = data.where((jasa) {
          final String idCabangJasa = (jasa['id_cabang'] ?? jasa['cabang_id'] ?? "").toString().replaceAll('"', '').trim();
          return listCabangOwner.contains(idCabangJasa);
        }).toList();

        // Hindari duplikasi nama untuk tampilan gabungan
        final seenNames = <String>{};
        _jasaList = allMyJasa.where((item) {
          final name = (item['nama_layanan'] ?? "").toString().toLowerCase().trim();
          return seenNames.add(name);
        }).toList();
        
        _filteredJasaList = List.from(_jasaList);
        _loadingJasa = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingJasa = false);
    }
  }

  void _filterJasa(String query) {
    setState(() {
      _filteredJasaList = query.isEmpty
          ? _jasaList
          : _jasaList.where((j) {
              final nama = (j['nama_layanan'] ?? '').toString().toLowerCase();
              final desc = (j['deskripsi'] ?? '').toString().toLowerCase();
              return nama.contains(query.toLowerCase()) || desc.contains(query.toLowerCase());
            }).toList();
    });
  }

  String _formatHarga(dynamic number) {
    double value = 0;
    if (number is int) value = number.toDouble();
    else if (number is double) value = number;
    else if (number is String) value = double.tryParse(number) ?? 0;

    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(value);
  }

  Future<void> _goToEditPage({dynamic item}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditJasaPage(
          jasaData: item,
          semuaIdCabang: _semuaIdCabang,
        ),
      ),
    );
    if (result == true && mounted) {
      _loadJasa();
    }
  }

  void _goToDetailPage(dynamic item) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JasaPageDetail(
          jasaData: item,
          semuaIdCabang: _semuaIdCabang,
        ),
      ),
    );
    if (result == true && mounted) {
      _loadJasa();
    }
  }

  void _confirmHapus(dynamic item) {
    final String namaLayanan = item['nama_layanan'] ?? 'Tanpa Nama';
    final String idJasa = (item['id_katalog_jasa'] ?? item['id_jasa'] ?? item['id'] ?? '').toString();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1A2236),
        title: const Text('Hapus Jasa', style: TextStyle(color: Colors.white)),
        content: Text(
          'Hapus "$namaLayanan" dari SEMUA cabang?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(dialogContext);
              setState(() => _loadingJasa = true);

              final ok = await _jasaService.deleteKatalogJasaSemuaCabang(
                idKatalogJasaUtama: idJasa,
                idCabangList: _semuaIdCabang,
                namaLayanan: namaLayanan,
              );

              if (!mounted) return;

              if (ok) {
                await _loadJasa();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Jasa berhasil dihapus dari semua cabang'), backgroundColor: Colors.green),
                );
              } else {
                setState(() => _loadingJasa = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Gagal menghapus jasa'), backgroundColor: Colors.redAccent),
                );
              }
            },
            child: const Text('Hapus Semua', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color mainBg = Color(0xFF0A0E1A);
    const Color cardBg = Color(0xFF1A2236);
    const Color accentColor = Color(0xFFE8A020);

    return Scaffold(
      backgroundColor: mainBg,
      appBar: AppBar(
        backgroundColor: mainBg,
        elevation: 0,
        title: const Text('Layanan Jasa', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: accentColor,
        onPressed: () async {
          final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => TambahJasaPage(semuaIdCabang: _semuaIdCabang)));
          if (result == true) _loadJasa();
        },
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Tambah Jasa', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),

            // Search bar
            TextField(
              controller: _searchController,
              onChanged: _filterJasa,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Cari katalog jasa...',
                hintStyle: const TextStyle(color: Colors.white38),
                prefixIcon: const Icon(Icons.search, color: accentColor),
                filled: true,
                fillColor: cardBg,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),

            // Konten
            const Text('Katalog Layanan Jasa', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Expanded(
              child: _loadingJasa
                  ? const Center(child: CircularProgressIndicator(color: accentColor))
                  : RefreshIndicator(
                      onRefresh: () => _loadJasa(),
                      color: accentColor,
                      child: _filteredJasaList.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                                const Center(child: Text('Jasa tidak ditemukan', style: TextStyle(color: Colors.white38))),
                              ],
                            )
                          : ListView.separated(
                              itemCount: _filteredJasaList.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 12),
                              itemBuilder: (_, i) => _JasaCard(
                                item: _filteredJasaList[i],
                                hargaFormatted: _formatHarga(_filteredJasaList[i]['estimasi_harga']),
                                onTap: () => _goToDetailPage(_filteredJasaList[i]),
                                onEdit: () => _goToEditPage(item: _filteredJasaList[i]),
                                onHapus: () => _confirmHapus(_filteredJasaList[i]),
                              ),
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JasaCard extends StatelessWidget {
  final dynamic item;
  final String hargaFormatted;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onHapus;

  const _JasaCard({
    required this.item,
    required this.hargaFormatted,
    required this.onTap,
    required this.onEdit,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    final isAktif = (item['status_jasa'] ?? '').toString().toLowerCase() == 'aktif';
    final String? gambarUrl = item['gambar'];

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(color: const Color(0xFF1A2236), borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: (gambarUrl != null && gambarUrl.isNotEmpty)
                  ? Image.network(gambarUrl, width: 80, height: 80, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _imgPlaceholder())
                  : _imgPlaceholder(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['nama_layanan'] ?? 'Tanpa Nama',
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: isAktif ? Colors.green.withOpacity(0.15) : Colors.grey.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: isAktif ? Colors.green : Colors.grey, width: 1),
                              ),
                              child: Text(
                                isAktif ? 'Aktif' : 'Nonaktif',
                                style: TextStyle(color: isAktif ? Colors.greenAccent : Colors.white70, fontSize: 10, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 24, width: 24,
                        child: PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.more_vert, color: Colors.white70, size: 20),
                          color: const Color(0xFF1A2236),
                          elevation: 4,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          onSelected: (value) {
                            if (value == 'edit') onEdit();
                            if (value == 'hapus') onHapus();
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(children: [Icon(Icons.edit, color: Color(0xFFE8A020), size: 18), SizedBox(width: 8), Text('Edit', style: TextStyle(color: Colors.white))]),
                            ),
                            const PopupMenuItem(
                              value: 'hapus',
                              child: Row(children: [Icon(Icons.delete, color: Colors.redAccent, size: 18), SizedBox(width: 8), Text('Hapus', style: TextStyle(color: Colors.white))]),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(item['deskripsi'] ?? 'Tidak ada deskripsi', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(hargaFormatted, style: const TextStyle(color: Color(0xFFE8A020), fontSize: 15, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('Garansi: ${item['garansi'] ?? 'Tidak ada'}', style: const TextStyle(color: Colors.white38, fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
        width: 80, height: 80,
        color: const Color(0xFF0A0E1A),
        child: const Icon(Icons.build_rounded, color: Colors.white24, size: 28),
      );
}