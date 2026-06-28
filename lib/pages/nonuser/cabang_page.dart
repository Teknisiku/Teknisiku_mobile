import 'package:flutter/material.dart';
import 'package:teknisiku/service/cabangowner_service.dart';
import 'package:teknisiku/pages/nonuser/cabang_page_detail.dart';

class CabangPage extends StatefulWidget {
  const CabangPage({super.key});
  @override
  State<CabangPage> createState() => _CabangPageState();
}

class _CabangPageState extends State<CabangPage> {
  final CabangOwnerService _service = CabangOwnerService();
  List<dynamic> _daftarCabang = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCabang();
  }

  Future<void> _loadCabang({String query = ''}) async {
    setState(() => _isLoading = true);
    final data = await _service.getDaftarCabang(searchQuery: query);
    setState(() { _daftarCabang = data; _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(title: const Text("Manajemen Cabang", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), backgroundColor: const Color(0xFF020C1B)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              onChanged: (value) => _loadCabang(query: value),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(hintText: "Cari cabang...", hintStyle: const TextStyle(color: Colors.grey), prefixIcon: const Icon(Icons.search, color: Colors.grey), filled: true, fillColor: const Color(0xFF0A192F), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
            ),
          ),
          Expanded(
            child: _isLoading ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00))) : ListView.builder(
              itemCount: _daftarCabang.length,
              itemBuilder: (context, index) {
                final cabang = _daftarCabang[index];
                bool isActive = cabang['status_toko'] == true;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Material(
                    color: const Color(0xFF0A192F),
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => CabangPageDetail(idCabang: cabang['id_cabang']))),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(cabang['nama_cabang'] ?? "Nama Cabang", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)), Text(cabang['alamat_lengkap'] ?? "-", style: const TextStyle(color: Colors.grey, fontSize: 13))])),
                            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: isActive ? Colors.blueAccent.withOpacity(0.2) : Colors.grey.withOpacity(0.2), borderRadius: BorderRadius.circular(8)), child: Text(isActive ? "BUKA" : "TUTUP", style: TextStyle(color: isActive ? Colors.blueAccent : Colors.grey, fontSize: 12))),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}