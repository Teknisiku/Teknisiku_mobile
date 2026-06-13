import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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
  
  List<dynamic> _allCabang = [];
  List<dynamic> _allKatalogJasa = [];
  List<dynamic> _filteredKatalogJasa = [];
  
  bool _isLoading = true;

  // Getter SEMUA ID CABANG
  List<String> get _semuaIdCabang => _allCabang
      .map((c) => (c['id_cabang'] ?? c['id']).toString())
      .where((id) => id.isNotEmpty)
      .toList();

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      _jasaService.getCabangOwner(),
      _jasaService.getKatalogJasa(),
    ]);
    
    if (!mounted) return;
    setState(() {
      _allCabang = results[0];
      final List<dynamic> fetchedJasa = results[1];
      
      _allKatalogJasa = fetchedJasa.where((jasa) {
        final String idCabangJasa = (jasa['id_cabang'] ?? jasa['cabang_id'] ?? "").toString();
        return _allCabang.any((c) => (c['id_cabang'] ?? c['id'] ?? '').toString() == idCabangJasa);
      }).toList();

      _filterData();
      _isLoading = false;
    });
  }

  void _filterData() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredKatalogJasa = _allKatalogJasa.where((item) {
        final String namaLayanan = (item['nama_layanan'] ?? "").toString().toLowerCase();
        return namaLayanan.contains(query);
      }).toList();

      // Mencegah duplikasi nama jasa karena view gabungan
      final seenNames = <String>{};
      _filteredKatalogJasa.retainWhere((item) {
        final name = item['nama_layanan']?.toString().toLowerCase() ?? '';
        return seenNames.add(name); 
      });
    });
  }

  String formatRupiah(dynamic number) {
    if (number == null) return "Rp 0";
    final formatter = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);
    return formatter.format(number is int ? number : double.parse(number.toString()).toInt());
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF041023); 
    const Color cardBg = Color(0xFF14253A); 
    const Color buttonBlue = Color(0xFF1E6AFB); 
    const Color secondaryBg = Color(0xFF0A192F);

    return Scaffold(
      backgroundColor: primaryBg,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => TambahJasaPage(semuaIdCabang: _semuaIdCabang)));
          if (result == true) _fetchData();
        },
        backgroundColor: buttonBlue,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Tambah Jasa", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchData,
          color: Colors.orange,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Layanan Jasa", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),

                Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: secondaryBg, 
                    borderRadius: BorderRadius.circular(12), 
                    border: Border.all(color: Colors.white.withOpacity(0.05)),
                  ),
                  child: TextField(
                    controller: _searchController, 
                    onChanged: (val) => _filterData(),
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: "Cari nama jasa...", 
                      hintStyle: const TextStyle(color: Colors.white24, fontSize: 13), 
                      prefixIcon: const Icon(Icons.search, color: Colors.white24, size: 20), 
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                if (_isLoading)
                  const Center(child: Padding(padding: EdgeInsets.only(top: 50), child: CircularProgressIndicator(color: buttonBlue)))
                else if (_filteredKatalogJasa.isEmpty)
                  const Center(child: Padding(padding: EdgeInsets.only(top: 50), child: Text("Tidak ada jasa ditemukan", style: TextStyle(color: Colors.white54))))
                else
                  ListView.builder(
                    shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                    itemCount: _filteredKatalogJasa.length,
                    itemBuilder: (context, index) {
                      final item = _filteredKatalogJasa[index] as Map<String, dynamic>;
                      return _buildKatalogCard(item, cardBg, buttonBlue);
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKatalogCard(Map<String, dynamic> item, Color cardBg, Color buttonBlue) {
    final String namaLayanan = item['nama_layanan'] ?? 'Tanpa Nama';
    final String deskripsi = item['deskripsi'] ?? 'Tidak ada deskripsi';
    final String hargaStr = formatRupiah(item['estimasi_harga']);
    final String? gambarUrl = item['gambar'];
    final bool isAktif = (item['status_jasa'] ?? '').toString().toLowerCase() == 'aktif';

    return InkWell(
      onTap: () async {
        final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => JasaPageDetail(jasaData: item, semuaIdCabang: _semuaIdCabang)));
        if (result == true) _fetchData();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 45, height: 45,
                      decoration: BoxDecoration(
                        color: Colors.grey[300], shape: BoxShape.circle,
                        image: (gambarUrl != null && gambarUrl.isNotEmpty) ? DecorationImage(image: NetworkImage(gambarUrl), fit: BoxFit.cover) : null,
                      ),
                      child: (gambarUrl == null || gambarUrl.isEmpty) ? const Icon(Icons.build_rounded, color: Colors.grey) : null,
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: MediaQuery.of(context).size.width * 0.45,
                          child: Text(namaLayanan, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(height: 4),
                        Text(isAktif ? "Aktif" : "Nonaktif", style: TextStyle(color: isAktif ? Colors.greenAccent : Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(deskripsi, style: const TextStyle(color: Colors.white54, fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 16),
            Container(
              width: double.infinity, height: 40,
              decoration: BoxDecoration(color: buttonBlue, borderRadius: BorderRadius.circular(8)),
              child: Center(child: Text(hargaStr, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            ),
          ],
        ),
      ),
    );
  }
}