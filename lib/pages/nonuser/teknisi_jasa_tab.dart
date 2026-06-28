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
    const Color cardBg = Color(0xFF0A192F);
    const Color accentColor = Color(0xFFFF8C00);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: accentColor));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          
          // Search Bar
          TextField(
            controller: _searchController,
            onChanged: _filterJasa,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Cari layanan jasa...',
              hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
              prefixIcon: const Icon(Icons.search, color: accentColor, size: 20),
              filled: true,
              fillColor: cardBg,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.white10)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.white10)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: accentColor)),
            ),
          ),
          const SizedBox(height: 16),

          // List Jasa Cabang
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadJasa,
              color: accentColor,
              child: _filteredJasaList.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                        const Center(
                          child: Text('Layanan jasa tidak ditemukan di cabang ini', style: TextStyle(color: Colors.grey)),
                        ),
                      ],
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _filteredJasaList.length,
                      itemBuilder: (_, i) {
                        final item = _filteredJasaList[i];
                        final isAktif = (item['status_jasa'] ?? '').toString().toLowerCase() == 'aktif';
                        final String? gambarUrl = item['gambar'];

                        return GestureDetector(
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
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: cardBg, 
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white10)
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Ikon atau Gambar
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.05),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: (gambarUrl != null && gambarUrl.isNotEmpty)
                                        ? Image.network(gambarUrl, width: 56, height: 56, fit: BoxFit.cover, 
                                            errorBuilder: (_, __, ___) => const Icon(Icons.build_rounded, color: accentColor, size: 28))
                                        : const Icon(Icons.build_rounded, color: accentColor, size: 28),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                
                                // Detail Jasa
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item['nama_layanan'] ?? 'Tanpa Nama',
                                              maxLines: 1, overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: isAktif ? Colors.green.withOpacity(0.15) : Colors.grey.withOpacity(0.15),
                                              borderRadius: BorderRadius.circular(4),
                                              border: Border.all(color: isAktif ? Colors.green : Colors.grey, width: 1),
                                            ),
                                            child: Text(
                                              isAktif ? 'Aktif' : 'Nonaktif',
                                              style: TextStyle(color: isAktif ? Colors.greenAccent : Colors.grey, fontSize: 10, fontWeight: FontWeight.w600),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item['deskripsi'] ?? 'Tidak ada deskripsi', 
                                        maxLines: 2, 
                                        overflow: TextOverflow.ellipsis, 
                                        style: const TextStyle(color: Colors.grey, fontSize: 11)
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(_formatHarga(item['estimasi_harga']), style: const TextStyle(color: accentColor, fontSize: 13, fontWeight: FontWeight.bold)),
                                          Text('Garansi: ${item['garansi'] ?? '-'}', style: const TextStyle(color: Colors.grey, fontSize: 11)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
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
