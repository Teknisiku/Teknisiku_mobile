import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:teknisiku/service/jasa_service.dart';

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
  
  String? _selectedBranchId;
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
        _selectedBranchId ??= "all";
        _filterData();
        _isLoading = false;
      });
    }
  }

  void _filterData() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredKatalogJasa = _allKatalogJasa.where((item) {
        final String branchId = (item['id_cabang'] ?? "").toString();
        final String namaLayanan = (item['nama_layanan'] ?? "").toString().toLowerCase();
        
        bool matchesBranch = _selectedBranchId == "all" || branchId == _selectedBranchId;
        bool matchesQuery = namaLayanan.contains(query);
        
        return matchesBranch && matchesQuery;
      }).toList();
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
                Row(
                  children: [
                    InkWell(
                      onTap: () {
                        if (widget.onBack != null) {
                          widget.onBack!(); 
                        } else if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Text("Layanan Jasa", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: () async {
                      // Panggil class TambahJasaPage yang ada di bawah file ini
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => TambahJasaPage(cabangList: _allCabang)),
                      );
                      if (result == true) _fetchData();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: buttonBlue,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text("Tambah Jasa", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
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
                      onChanged: (val) => setState(() {
                        _selectedBranchId = val;
                        _filterData();
                      }),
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
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: ElevatedButton(
                    onPressed: () async {
                      // Panggil class EditJasaPage yang ada di bawah file ini
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => EditJasaPage(jasaData: item, cabangList: _allCabang)),
                      );
                      if (result == true) _fetchData();
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: buttonOrange, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), elevation: 0),
                    child: const Text("Edit", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: OutlinedButton(
                    onPressed: () => _hapusJasa(idKatalogJasa),
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white24), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                    child: const Text("Hapus", style: TextStyle(color: Colors.white70)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


// =========================================================
// 2. HALAMAN TAMBAH JASA
// =========================================================
class TambahJasaPage extends StatefulWidget {
  final List<dynamic> cabangList;
  const TambahJasaPage({super.key, required this.cabangList});

  @override
  State<TambahJasaPage> createState() => _TambahJasaPageState();
}

class _TambahJasaPageState extends State<TambahJasaPage> {
  final JasaService _jasaService = JasaService();
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _deskripsiController = TextEditingController();
  final TextEditingController _hargaController = TextEditingController();
  final TextEditingController _garansiController = TextEditingController();

  String? _selectedCabangId;
  Uint8List? _imageBytes;
  String? _imageName;
  bool _isSaving = false;

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _imageBytes = bytes;
        _imageName = pickedFile.name;
      });
    }
  }

  Future<void> _handleSimpan() async {
    if (_namaController.text.isEmpty || _hargaController.text.isEmpty || _deskripsiController.text.isEmpty || _selectedCabangId == null || _imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Mohon lengkapi semua data dan gambar!"), backgroundColor: Colors.orange));
      return;
    }

    setState(() => _isSaving = true);
    final success = await _jasaService.createKatalogJasa(
      idCabang: _selectedCabangId!,
      namaLayanan: _namaController.text.trim(),
      estimasiHarga: _hargaController.text.trim(),
      deskripsi: _deskripsiController.text.trim(),
      statusJasa: "aktif",
      garansi: _garansiController.text.isEmpty ? "Tidak ada" : _garansiController.text.trim(),
      gambarBytes: _imageBytes!,
      gambarName: _imageName!,
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (success != null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Jasa berhasil ditambahkan!"), backgroundColor: Colors.green));
        Navigator.pop(context, true); 
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal menambahkan jasa. Coba lagi."), backgroundColor: Colors.redAccent));
      }
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _deskripsiController.dispose();
    _hargaController.dispose();
    _garansiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF041023);
    const Color fieldBg = Color(0xFF14253A);
    const Color accentBlue = Color(0xFF1E6AFB);

    return Scaffold(
      backgroundColor: primaryBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white24)),
                      child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Text("Tambah Jasa", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 32),

              _buildLabel("Pilih Cabang Jasa"),
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: fieldBg, borderRadius: BorderRadius.circular(12)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCabangId,
                    dropdownColor: fieldBg,
                    isExpanded: true,
                    hint: const Text("Pilih cabang lokasi jasa...", style: TextStyle(color: Colors.white24, fontSize: 13)),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white54),
                    items: widget.cabangList.map((branch) {
                      return DropdownMenuItem(
                        value: branch['id_cabang'].toString(),
                        child: Text(branch['nama_cabang'] ?? "Cabang", style: const TextStyle(color: Colors.white, fontSize: 14)),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedCabangId = val),
                  ),
                ),
              ),

              _buildLabel("Nama Jasa Servis / Layanan"),
              _buildTextField(_namaController, "Masukkan nama layanan atau jasa servis"),
              _buildLabel("Deskripsi Jasa Servis / Layanan"),
              _buildTextField(_deskripsiController, "Masukkan deskripsi layanan...", maxLines: 3),
              _buildLabel("Harga Jasa Servis / Layanan"),
              _buildTextField(_hargaController, "Masukkan nominal harga...", keyboardType: TextInputType.number),
              _buildLabel("Garansi Layanan"),
              _buildTextField(_garansiController, "Contoh: 30 Hari (Boleh dikosongkan)"),

              _buildLabel("Gambar Jasa / Ilustrasi"),
              InkWell(
                onTap: _pickImage,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  height: 160,
                  decoration: BoxDecoration(color: fieldBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
                  child: _imageBytes == null
                      ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_photo_alternate_rounded, color: Colors.white24, size: 40), SizedBox(height: 8), Text("Ketuk untuk upload gambar", style: TextStyle(color: Colors.white24, fontSize: 13))])
                      : ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(_imageBytes!, fit: BoxFit.cover)),
                ),
              ),
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleSimpan,
                  style: ElevatedButton.styleFrom(backgroundColor: accentBlue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: _isSaving ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text("Simpan", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Padding(padding: const EdgeInsets.only(bottom: 8, left: 4), child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)));
  Widget _buildTextField(TextEditingController controller, String hint, {int maxLines = 1, TextInputType? keyboardType}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(color: const Color(0xFF14253A), borderRadius: BorderRadius.circular(12)),
      child: TextField(controller: controller, maxLines: maxLines, keyboardType: keyboardType, style: const TextStyle(color: Colors.white, fontSize: 14), decoration: InputDecoration(hintText: hint, hintStyle: const TextStyle(color: Colors.white24, fontSize: 13), border: InputBorder.none, contentPadding: const EdgeInsets.all(16))),
    );
  }
}


// =========================================================
// 3. HALAMAN EDIT JASA
// =========================================================
class EditJasaPage extends StatefulWidget {
  final Map<String, dynamic> jasaData;
  final List<dynamic> cabangList;

  const EditJasaPage({super.key, required this.jasaData, required this.cabangList});

  @override
  State<EditJasaPage> createState() => _EditJasaPageState();
}

class _EditJasaPageState extends State<EditJasaPage> {
  final JasaService _jasaService = JasaService();
  final ImagePicker _picker = ImagePicker();

  late TextEditingController _namaController;
  late TextEditingController _deskripsiController;
  late TextEditingController _hargaController;
  late TextEditingController _garansiController;

  String? _selectedCabangId;
  String? _existingImageUrl;
  Uint8List? _newImageBytes;
  String? _newImageName;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController(text: widget.jasaData['nama_layanan'] ?? '');
    _deskripsiController = TextEditingController(text: widget.jasaData['deskripsi'] ?? '');
    _hargaController = TextEditingController(text: (widget.jasaData['estimasi_harga'] ?? '').toString());
    _garansiController = TextEditingController(text: widget.jasaData['garansi'] ?? '');
    
    _existingImageUrl = widget.jasaData['gambar'];
    final String cabangId = (widget.jasaData['id_cabang'] ?? '').toString();
    if (widget.cabangList.any((b) => b['id_cabang'].toString() == cabangId)) {
      _selectedCabangId = cabangId;
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _deskripsiController.dispose();
    _hargaController.dispose();
    _garansiController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _newImageBytes = bytes;
        _newImageName = pickedFile.name;
      });
    }
  }

  Future<void> _handleUpdate() async {
    if (_namaController.text.isEmpty || _hargaController.text.isEmpty || _selectedCabangId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Nama, Harga, dan Cabang wajib diisi"), backgroundColor: Colors.orange));
      return;
    }

    setState(() => _isSaving = true);
    final success = await _jasaService.updateKatalogJasa(
      idKatalogJasa: widget.jasaData['id_katalog_jasa'].toString(),
      namaLayanan: _namaController.text.trim(),
      estimasiHarga: _hargaController.text.trim(),
      deskripsi: _deskripsiController.text.trim(),
      statusJasa: widget.jasaData['status_jasa'] ?? 'aktif',
      garansi: _garansiController.text.isEmpty ? "Tidak ada" : _garansiController.text.trim(),
      gambarBytes: _newImageBytes,
      gambarName: _newImageName,
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (success != null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Jasa berhasil diperbarui"), backgroundColor: Colors.green));
        Navigator.pop(context, true); 
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal memperbarui jasa"), backgroundColor: Colors.redAccent));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF041023);
    const Color fieldBg = Color(0xFF14253A);
    const Color accentBlue = Color(0xFF1E6AFB);

    return Scaffold(
      backgroundColor: primaryBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white24)), child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18)),
                  ),
                  const SizedBox(width: 16),
                  const Text("Edit Jasa", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 40),

              _buildLabel("Pindah Cabang (Opsional)"),
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: fieldBg, borderRadius: BorderRadius.circular(12)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCabangId,
                    dropdownColor: fieldBg,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white54),
                    items: widget.cabangList.map((branch) {
                      return DropdownMenuItem(value: branch['id_cabang'].toString(), child: Text(branch['nama_cabang'], style: const TextStyle(color: Colors.white)));
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedCabangId = val),
                  ),
                ),
              ),

              _buildLabel("Nama Jasa Servis / Layanan"),
              _buildTextField(_namaController, "Masukkan nama layanan atau jasa servis"),
              _buildLabel("Deskripsi Jasa Servis / Layanan"),
              _buildTextField(_deskripsiController, "Masukkan deskripsi layanan...", maxLines: 3),
              _buildLabel("Harga Jasa Servis / Layanan"),
              _buildTextField(_hargaController, "Masukkan nominal harga...", keyboardType: TextInputType.number),
              _buildLabel("Garansi"),
              _buildTextField(_garansiController, "Contoh: 30 Hari"),

              _buildLabel("Ganti Gambar (Biarkan jika tidak ingin diubah)"),
              InkWell(
                onTap: _pickImage,
                child: Container(
                  width: double.infinity,
                  height: 150,
                  decoration: BoxDecoration(color: fieldBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _newImageBytes != null
                        ? Image.memory(_newImageBytes!, fit: BoxFit.cover)
                        : (_existingImageUrl != null && _existingImageUrl!.isNotEmpty)
                            ? Image.network(_existingImageUrl!, fit: BoxFit.cover)
                            : const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_photo_alternate_rounded, color: Colors.white24, size: 40), SizedBox(height: 8), Text("Tambah Gambar Jasa", style: TextStyle(color: Colors.white24, fontSize: 12))]),
                  ),
                ),
              ),
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleUpdate,
                  style: ElevatedButton.styleFrom(backgroundColor: accentBlue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: _isSaving ? const CircularProgressIndicator(color: Colors.white) : const Text("Simpan Perubahan", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Padding(padding: const EdgeInsets.only(bottom: 8, left: 4), child: Text(text, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)));
  Widget _buildTextField(TextEditingController controller, String hint, {int maxLines = 1, TextInputType? keyboardType}) {
    return Container(margin: const EdgeInsets.only(bottom: 20), decoration: BoxDecoration(color: const Color(0xFF14253A), borderRadius: BorderRadius.circular(12)), child: TextField(controller: controller, maxLines: maxLines, keyboardType: keyboardType, style: const TextStyle(color: Colors.white, fontSize: 14), decoration: InputDecoration(hintText: hint, hintStyle: const TextStyle(color: Colors.white24), border: InputBorder.none, contentPadding: const EdgeInsets.all(16))));
  }
}