import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:teknisiku/pages/nonuser/jasa_page_detail.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/teknisi_jasa_service.dart'; 

class TeknisiJasaTab extends StatefulWidget {
  const TeknisiJasaTab({super.key});

  @override
  State<TeknisiJasaTab> createState() => _TeknisiJasaTabState();
}

class _TeknisiJasaTabState extends State<TeknisiJasaTab> {
  final TeknisiJasaService _service = TeknisiJasaService();
  
  List<dynamic> _jasaList = [];
  List<dynamic> _filteredJasaList = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadJasa();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadJasa() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final data = await _service.getJasaTeknisi();
      if (!mounted) return;

      setState(() {
        _jasaList = data;
        _filteredJasaList = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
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

    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(value);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFFE8A020)));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search Bar
          TextField(
            controller: _searchController,
            onChanged: _filterJasa,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Cari layanan jasa...',
              hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
              prefixIcon: const Icon(Icons.search, color: Color(0xFFE8A020), size: 20),
              filled: true,
              fillColor: const Color(0xFF151D30),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),

          // List Jasa Cabang
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadJasa,
              color: const Color(0xFFE8A020),
              child: _filteredJasaList.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.build_circle_outlined,
                              color: Colors.white24,
                              size: 48,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Layanan jasa tidak ditemukan\natau cabang belum memiliki layanan.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white38),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF151D30),
                              ),
                              onPressed: _loadJasa,
                              icon: const Icon(Icons.refresh,
                                  color: Color(0xFFE8A020), size: 16),
                              label: const Text('Muat Ulang',
                                  style: TextStyle(color: Colors.white)),
                            ),
                          ],
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _filteredJasaList.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final item = _filteredJasaList[i];
                        return _JasaCardTeknisi(
                          item: item,
                          hargaFormatted: _formatHarga(item['estimasi_harga']),
                          onTap: () {
                            final String branchId = (item['id_cabang'] ?? item['cabang_id'] ?? AuthService.currentUserProfile?['id_cabang'] ?? '').toString();
                            final List<String> branchList = branchId.isNotEmpty ? [branchId] : [];
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => JasaPageDetail(
                                  jasaData: item,
                                  semuaIdCabang: branchList,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JasaCardTeknisi extends StatelessWidget {
  final Map<String, dynamic> item;
  final String hargaFormatted;
  final VoidCallback onTap;

  const _JasaCardTeknisi({
    required this.item,
    required this.hargaFormatted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final String nama = (item['nama_layanan'] ?? 'Tanpa Nama').toString();
    final String deskripsi = (item['deskripsi'] ?? 'Tidak ada deskripsi').toString();
    final String garansi = (item['garansi'] ?? '-').toString();
    final bool isAktif = (item['status_jasa'] ?? '').toString().toLowerCase() == 'aktif';
    final String urlGambar = (item['gambar'] ?? '').toString();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF151D30),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.04)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: urlGambar.isNotEmpty
                  ? Image.network(
                      urlGambar,
                      width: 85,
                      height: 85,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _imgPlaceholder(),
                    )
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
                              nama,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: isAktif
                                    ? Colors.green.withOpacity(0.15)
                                    : Colors.grey.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: isAktif ? Colors.green : Colors.grey,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                isAktif ? 'Aktif' : 'Nonaktif',
                                style: TextStyle(
                                  color: isAktif ? Colors.greenAccent : Colors.white54,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    deskripsi,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        hargaFormatted,
                        style: const TextStyle(
                          color: Color(0xFFE8A020),
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Garansi: $garansi',
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
        width: 85,
        height: 85,
        decoration: BoxDecoration(
          color: const Color(0xFF0A0E1A),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.build_rounded,
          color: Color(0xFFE8A020),
          size: 28,
        ),
      );
}
