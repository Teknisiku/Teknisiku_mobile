import 'package:flutter/material.dart';
import 'package:teknisiku/pages/user/cabang_jasa.dart';
import 'package:teknisiku/pages/user/cabang_produk.dart';
import 'package:teknisiku/service/cabang_service.dart';
import 'package:teknisiku/components/device_picker_modal.dart';
import 'package:teknisiku/pages/user/konsultasi.dart';

class CabangDetailPage extends StatefulWidget {
  final String idCabang;

  const CabangDetailPage({super.key, required this.idCabang});

  @override
  State<CabangDetailPage> createState() => _CabangDetailPageState();
}

class _CabangDetailPageState extends State<CabangDetailPage> {
  final CabangService _cabangService = CabangService();
  String _selectedTab = "Deskripsi";
  Map<String, dynamic>? _branchData;
  Map<String, dynamic>? _selectedDevice;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBranchDetail();
  }

  Future<void> _fetchBranchDetail() async {
    final data = await _cabangService.getCabangDetail(widget.idCabang);
    if (mounted) {
      setState(() {
        _branchData = data;
        _isLoading = false;
      });
    }
  }

  void _showDevicePicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => DevicePickerModal(
          scrollController: scrollController,
          onDeviceSelected: (device) {
            setState(() {
              _selectedDevice = device;
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF020C1B),
        body: Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00))),
      );
    }

    if (_branchData == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF020C1B),
        appBar: AppBar(
          backgroundColor: Colors.transparent, 
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: const Center(child: Text("Data cabang tidak ditemukan", style: TextStyle(color: Colors.white))),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: Stack(
        children: [
          // 1. KONTEN UTAMA DENGAN SCROLL
          Positioned.fill(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 180), 
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildImageHeader(_branchData!['gambar']),
                  Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTabs(),
                        const SizedBox(height: 16),
                        _buildTabContent(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. APP BAR (BACK & TITLE)
          _buildCustomAppBar(context),

          // 3. STICKY BOTTOM (SELECTOR & BUTTON)
          _buildStickyBottom(),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    switch (_selectedTab) {
      case "jasa":
        return CabangJasaTab(
          idCabang: widget.idCabang,
          selectedDevice: _selectedDevice,
          onSelectDevice: _showDevicePicker,
        );
      case "Produk":
        return CabangKomponenTab(
          idCabang: widget.idCabang,
          selectedDevice: _selectedDevice,
          onSelectDevice: _showDevicePicker,
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildBadges(),
            const SizedBox(height: 20),
            _buildStoreInfo(),
            const SizedBox(height: 24),
            _buildOpeningHours(),
            const SizedBox(height: 28),
            _buildMapSection(),
            const SizedBox(height: 32),
            _buildReviewSection(),
          ],
        );
    }
  }

  // --- WIDGET HELPER ---

  Widget _buildImageHeader(String? imageUrl) {
    return Stack(
      children: [
        Container(
          height: 280,
          width: double.infinity,
          decoration: BoxDecoration(
            image: DecorationImage(
              image: NetworkImage(imageUrl ?? 'https://images.unsplash.com/photo-1588702547319-fce748db7070?q=80&w=800'),
              fit: BoxFit.cover,
            ),
          ),
        ),
        Positioned(
          bottom: 16,
          left: 16,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: Color(0xFF0A192F), shape: BoxShape.circle),
            child: const Icon(Icons.favorite, color: Colors.white, size: 20),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomAppBar(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 10,
      left: 16,
      right: 16,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(color: Colors.black38, shape: BoxShape.circle),
              child: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          ),
          const Text("Detail cabang", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          const Icon(Icons.more_vert, color: Colors.white),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    List<String> tabs = ["Deskripsi", "jasa", "Produk"];
    return Row(
      children: tabs.map((tab) {
        bool isSelected = _selectedTab == tab;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: InkWell(
            onTap: () => setState(() => _selectedTab = tab),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF1E6AFB) : const Color(0xFF0A192F),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: isSelected ? Colors.transparent : Colors.white12),
              ),
              child: Text(tab, style: TextStyle(color: isSelected ? Colors.white : Colors.white54, fontSize: 12)),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBadges() {
    return Wrap(
      spacing: 8,
      children: [
        _buildTag(Icons.favorite_border, "Disukai", Colors.pink),
        _buildTag(null, "Universal", Colors.blue),
        _buildTag(null, "Windows", Colors.blueAccent),
        _buildTag(null, "Buka", const Color(0xFFFF8C00), isSolid: true),
      ],
    );
  }

  Widget _buildTag(IconData? icon, String label, Color color, {bool isSolid = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isSolid ? color : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        border: isSolid ? null : Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) Icon(icon, color: color, size: 12),
          if (icon != null) const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildStoreInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CircleAvatar(radius: 18, backgroundColor: Colors.white, child: Icon(Icons.computer, color: Colors.black, size: 20)),
        const SizedBox(height: 12),
        Text(_branchData!['nama_cabang'] ?? "Nama Cabang", style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Row(
          children: [
            Icon(Icons.star, color: Colors.orange, size: 16),
            Icon(Icons.star, color: Colors.orange, size: 16),
            Icon(Icons.star, color: Colors.orange, size: 16),
            Icon(Icons.star, color: Colors.orange, size: 16),
            Icon(Icons.star_half, color: Colors.orange, size: 16),
            SizedBox(width: 8),
            Text("4.8", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            SizedBox(width: 4),
            Text("(Dummy Review)", style: TextStyle(color: Colors.white38, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          "Cabang service terpercaya dengan teknisi berpengalaman. Kami melayani berbagai macam perbaikan perangkat Anda.", 
          style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5)
        ),
      ],
    );
  }

  Widget _buildOpeningHours() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: const Color(0xFF0A192F), borderRadius: BorderRadius.circular(12)),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text("Jam Buka", style: TextStyle(color: Colors.white, fontSize: 13)),
          Row(children: [Text("08:00 - 20:00", style: TextStyle(color: Colors.white38, fontSize: 13)), Icon(Icons.keyboard_arrow_down, color: Colors.white38)]),
        ],
      ),
    );
  }

  Widget _buildMapSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Alamat Toko", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(height: 160, width: double.infinity, color: Colors.white10, child: const Icon(Icons.map, color: Colors.white24, size: 40)),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Icon(Icons.location_on, color: Colors.white38, size: 16),
            const SizedBox(width: 8),
            Expanded(child: Text(_branchData!['alamat_lengkap'] ?? "Alamat tidak tersedia", style: const TextStyle(color: Colors.white38, fontSize: 11))),
          ],
        ),
      ],
    );
  }

  Widget _buildReviewSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Review", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFFF8C00), borderRadius: BorderRadius.circular(12)),
          child: const Row(
            children: [
              Icon(Icons.thumb_up, color: Colors.white, size: 30),
              SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("80%", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  Text("dari 204 pelanggan puas", style: TextStyle(color: Colors.white, fontSize: 11)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildReviewCard("Riko", "Puas", "Perbaikan Laptop", "Baru saja"),
      ],
    );
  }

  Widget _buildReviewCard(String name, String status, String service, String time) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF0A192F), borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(radius: 18, backgroundColor: Colors.white12, child: Icon(Icons.person, color: Colors.white38, size: 20)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)), const Text("⭐⭐⭐⭐", style: TextStyle(fontSize: 10))])),
              Text(time, style: const TextStyle(color: Colors.white38, fontSize: 10)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: status == "Puas" ? Colors.orange.shade800 : Colors.red.shade800, borderRadius: BorderRadius.circular(4)), child: Text(status, style: const TextStyle(color: Colors.white, fontSize: 10))),
              const SizedBox(width: 8),
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(4)), child: Text(service, style: const TextStyle(color: Colors.white54, fontSize: 10))),
            ],
          ),
          const SizedBox(height: 12),
          const Text("Layanan sangat memuaskan, teknisi ramah dan pengerjaan cepat.", style: TextStyle(color: Colors.white54, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildStickyBottom() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 25), 
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, const Color(0xFF020C1B).withOpacity(0.95)],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_selectedTab == "Produk") ...[
              _buildCheckoutBar(),
              const SizedBox(height: 12),
            ],
            _buildConsultationBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildConsultationBar() {
    final String deviceName = _selectedDevice?['nama'] ?? "Pilih Perangkat";
    final String deviceSub = _selectedDevice != null 
        ? "${_selectedDevice!['merk']} - ${_selectedDevice!['model']}"
        : "Klik untuk memilih";

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: _showDevicePicker,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0A192F), 
              borderRadius: BorderRadius.circular(12), 
              border: Border.all(color: const Color(0xFF1E6AFB), width: 1.5)
            ),
            child: Row(
              children: [
                const Icon(Icons.laptop, color: Colors.white, size: 18),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(deviceName, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                      Text(deviceSub, style: const TextStyle(color: Colors.white54, fontSize: 10)),
                    ],
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down, color: Colors.white54),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => KonsultasiPage(
                    idCabang: widget.idCabang,
                    initialDeviceId: _selectedDevice?['id_perangkat'],
                  ),
                ),
              );
            },
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            label: const Text("Konsultasi dengan teknisi", style: TextStyle(fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF8C00),
              foregroundColor: Colors.white,
              elevation: 5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCheckoutBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E6AFB),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10)],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text("Checkout", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          const SizedBox(
            height: 20,
            child: VerticalDivider(color: Colors.white54, thickness: 1),
          ),
          const Text("Rp. 0", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(12)),
            child: const Text("0 Item", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
