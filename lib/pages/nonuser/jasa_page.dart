import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:teknisiku/service/jasa_service.dart';
import 'package:teknisiku/pages/nonuser/tambah_jasa_page.dart';
import 'package:teknisiku/pages/nonuser/edit_jasa_page.dart';

// =========================================================
// 1. HALAMAN UTAMA (KATALOG JASA)
// =========================================================
class JasaPage extends StatefulWidget {
  final VoidCallback? onBack;

  const JasaPage({super.key, this.onBack});

  @override
  State<JasaPage> createState() => _JasaPageState();
}

class _JasaPageState extends State<JasaPage> {
  final JasaService _jasaService = JasaService();
  final TextEditingController _searchController = TextEditingController();
  
  List<dynamic> _allCabang = [];
  List<dynamic> _allKatalogJasa = [];
  List<dynamic> _filteredKatalogJasa = [];
  
  String _selectedBranchId = "all"; // Inisialisasi default
  bool _isLoading = true;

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
      _jasaService.getAllCabang(),
      _jasaService.getKatalogJasa(),
    ]);
    
    if (mounted) {
      setState(() {
        _allCabang = results[0];
        _allKatalogJasa = results[1];
        _filterData(); // Jalankan filter dengan kriteria yang sudah ada
        _isLoading = false;
      });
    }
  }

  void _filterData() {
    final query = _searchController.text.toLowerCase();
    // Filter dilakukan pada data lokal yang sudah di-fetch
    final filtered = _allKatalogJasa.where((item) {
      final String branchId = (item['id_cabang'] ?? "").toString();
      final String namaLayanan = (item['nama_layanan'] ?? "").toString().toLowerCase();
      
      bool matchesBranch = _selectedBranchId == "all" || branchId == _selectedBranchId;
      bool matchesQuery = namaLayanan.contains(query);
      
      return matchesBranch && matchesQuery;
    }).toList();

    setState(() {
      _filteredKatalogJasa = filtered;
    });
  }

  Future<void> _hapusJasa(String idJasa) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        title: const Text("Hapus Jasa", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text("Yakin ingin menghapus jasa ini dari katalog?", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false), 
            child: const Text("Batal", style: TextStyle(color: Colors.grey))
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true), 
            child: const Text("Hapus", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      final success = await _jasaService.deleteKatalogJasa(idJasa);
      
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Jasa berhasil dihapus"), backgroundColor: Colors.green));
          _fetchData();
        } else {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal menghapus jasa"), backgroundColor: Colors.redAccent));
        }
      }
    }
  }

  String formatRupiah(dynamic number) {
    if (number == null) return "Rp 0";
    final formatter = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);
    int value = number is int ? number : double.parse(number.toString()).toInt();
    return formatter.format(value);
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF041023); 
    const Color cardBg = Color(0xFF14253A); 
    const Color buttonBlue = Color(0xFF1E6AFB); 
    const Color buttonOrange = Color(0xFFF37B1D); 
    const Color secondaryBg = Color(0xFF0A192F);

    return Scaffold(
      backgroundColor: primaryBg,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => TambahJasaPage(cabangList: _allCabang)),
          );
          if (result == true) _fetchData();
        },
        backgroundColor: buttonBlue,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Tambah Jasa", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchData,
          color: buttonOrange,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Layanan Jasa", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),

                Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: secondaryBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => _filterData(),
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: const InputDecoration(
                      hintText: "Cari nama jasa...",
                      hintStyle: TextStyle(color: Colors.white24),
                      prefixIcon: Icon(Icons.search, color: Colors.white24),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: secondaryBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedBranchId,
                      dropdownColor: secondaryBg,
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: buttonOrange),
                      items: [
                        const DropdownMenuItem(value: "all", child: Text("Semua Cabang", style: TextStyle(color: Colors.white, fontSize: 14))),
                        ..._allCabang.map((branch) {
                          return DropdownMenuItem(
                            value: branch['id_cabang'].toString(),
                            child: Text(branch['nama_cabang'] ?? "Cabang", style: const TextStyle(color: Colors.white, fontSize: 14)),
                          );
                        }).toList(),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedBranchId = val;
                          });
                          _filterData();
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                const Text("Katalog Jasa", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),

                if (_isLoading)
                  const Center(child: Padding(padding: EdgeInsets.only(top: 50), child: CircularProgressIndicator(color: buttonBlue)))
                else if (_filteredKatalogJasa.isEmpty)
                  const Center(child: Padding(padding: EdgeInsets.only(top: 50), child: Text("Tidak ada jasa ditemukan", style: TextStyle(color: Colors.white54))))
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _filteredKatalogJasa.length,
                    itemBuilder: (context, index) {
                      return _buildKatalogCard(_filteredKatalogJasa[index], cardBg, buttonBlue, buttonOrange);
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKatalogCard(dynamic item, Color cardBg, Color buttonBlue, Color buttonOrange) {
    final String idKatalogJasa = (item['id_katalog_jasa'] ?? '').toString();
    final String namaLayanan = item['nama_layanan'] ?? 'Tanpa Nama';
    final String deskripsi = item['deskripsi'] ?? 'Tidak ada deskripsi';
    final String hargaStr = formatRupiah(item['estimasi_harga']);
    final String? gambarUrl = item['gambar'];
    final String statusJasa = (item['status_jasa'] ?? '').toString().toLowerCase();
    final bool isAktif = statusJasa == 'aktif';

    return Container(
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
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      shape: BoxShape.circle,
                      image: (gambarUrl != null && gambarUrl.isNotEmpty) ? DecorationImage(image: NetworkImage(gambarUrl), fit: BoxFit.cover) : null,
                    ),
                    child: (gambarUrl == null || gambarUrl.isEmpty) ? const Icon(Icons.build_rounded, color: Colors.grey) : null,
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isAktif ? Colors.green.withOpacity(0.15) : Colors.redAccent.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: isAktif ? Colors.green.withOpacity(0.3) : Colors.redAccent.withOpacity(0.3)),
                    ),
                    child: Text(isAktif ? "Aktif" : "Nonaktif", style: TextStyle(color: isAktif ? Colors.greenAccent : Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white70),
                color: const Color(0xFF14253A),
                onSelected: (value) async {
                  if (value == 'edit') {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => EditJasaPage(jasaData: item, cabangList: _allCabang)),
                    );
                    if (result == true) _fetchData();
                  } else if (value == 'delete') {
                    _hapusJasa(idKatalogJasa);
                  }
                },
                itemBuilder: (BuildContext context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_rounded, color: Colors.orange, size: 18),
                        SizedBox(width: 10),
                        Text("Edit Jasa", style: TextStyle(color: Colors.white, fontSize: 14)),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
                        SizedBox(width: 10),
                        Text("Hapus Jasa", style: TextStyle(color: Colors.white, fontSize: 14)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(namaLayanan, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(deskripsi, style: const TextStyle(color: Colors.white54, fontSize: 12, height: 1.4), maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            height: 40,
            decoration: BoxDecoration(color: buttonBlue, borderRadius: BorderRadius.circular(8)),
            child: Center(child: Text(hargaStr, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))),
          ),
        ],
      ),
    );
  }
}