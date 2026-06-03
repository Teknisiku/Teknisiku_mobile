import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../service/keranjang_service.dart';
import '../../../service/auth_service.dart';
import 'invoice_page.dart';

class DetailKeranjangPage extends StatefulWidget {
  final String idKatalogProduk;
  final String idCabang;
  final String idTeknisi;
  final String idPerangkat;
  final String namaProduk;
  final double hargaProduk;
  final String? gambarProduk;
  final String namaTeknisi;
  final String? fotoTeknisi;
  final String namaToko;
  final double? latitudeToko;
  final double? longitudeToko;
  final String alamatToko;

  const DetailKeranjangPage({
    super.key,
    required this.idKatalogProduk,
    required this.idCabang,
    required this.idTeknisi,
    required this.idPerangkat,
    required this.namaProduk,
    required this.hargaProduk,
    this.gambarProduk,
    required this.namaTeknisi,
    this.fotoTeknisi,
    required this.namaToko,
    this.latitudeToko,
    this.longitudeToko,
    required this.alamatToko,
  });

  @override
  State<DetailKeranjangPage> createState() => _DetailKeranjangPageState();
}

class _DetailKeranjangPageState extends State<DetailKeranjangPage> {
  final KeranjangService _service = KeranjangService();

  int _jumlah = 1;
  String _tipeAntrian = 'regular';
  String _metodeBayar = 'transfer';
  bool _isLoading = false;

  static const double _biayaAdmin = 2500;

  double get _totalBayar => (widget.hargaProduk * _jumlah) + _biayaAdmin;

  Future<void> _beliProduk() async {
    setState(() => _isLoading = true);

    final result = await _service.buatTransaksi(
      idPerangkat: widget.idPerangkat,
      idCabang: widget.idCabang,
      idTeknisi: widget.idTeknisi,
      tipeAntrian: _tipeAntrian,
      metodeBayar: _metodeBayar,
      totalBayar: _totalBayar,
    );

    setState(() => _isLoading = false);

    if (result != null) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => InvoicePage(transaksi: result),
        ),
      );
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal membuat transaksi. Coba lagi.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatRupiah(double amount) {
    final str = amount.toStringAsFixed(0);
    final buffer = StringBuffer();
    int counter = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      if (counter > 0 && counter % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
      counter++;
    }
    return 'Rp ${buffer.toString().split('').reversed.join()}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    _buildRincianJasa(),
                    const SizedBox(height: 16),
                    _buildTotalBiaya(),
                    const SizedBox(height: 24),
                    _buildAlamatToko(),
                    const SizedBox(height: 24),
                    _buildTipeAntrian(),
                    const SizedBox(height: 24),
                    _buildMetodeBayar(),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomSheet: _buildBottomButton(),
    );
  }

  // ─── APP BAR ─────────────────────────────────────────────────────────────────
  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: Color(0xFF0A192F),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 15),
            ),
          ),
          const Text(
            'Detail Keranjang',
            style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600),
          ),
          const Icon(Icons.more_vert, color: Colors.white),
        ],
      ),
    );
  }

  // ─── RINCIAN JASA ─────────────────────────────────────────────────────────────
  Widget _buildRincianJasa() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel('Rincian jasa'),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0A192F),
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    // Gambar produk
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: widget.gambarProduk != null
                          ? Image.network(
                              widget.gambarProduk!,
                              width: 70,
                              height: 70,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _produkPlaceholder(),
                            )
                          : _produkPlaceholder(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.namaProduk,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatRupiah(widget.hargaProduk),
                            style: const TextStyle(
                              color: Color(0xFF1E6AFB),
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.delete_outline,
                          color: Colors.white38, size: 22),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Quantity control
                Row(
                  children: [
                    _quantityButton(
                      icon: Icons.chevron_left,
                      onTap: () {
                        if (_jumlah > 1) setState(() => _jumlah--);
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        '$_jumlah',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                    _quantityButton(
                      icon: Icons.chevron_right,
                      color: const Color(0xFFFF8C00),
                      onTap: () => setState(() => _jumlah++),
                    ),
                  ],
                ),
                const Divider(color: Colors.white12, height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Biaya Admin',
                        style: TextStyle(color: Colors.white60, fontSize: 13)),
                    Text(
                      _formatRupiah(_biayaAdmin),
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required VoidCallback onTap,
    Color color = const Color(0xFF1E6AFB),
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          shape: BoxShape.circle,
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }

  Widget _produkPlaceholder() {
    return Container(
      width: 70,
      height: 70,
      color: const Color(0xFF1C2333),
      child: const Icon(Icons.inventory_2_outlined, color: Colors.white24),
    );
  }

  // ─── TOTAL BIAYA ─────────────────────────────────────────────────────────────
  Widget _buildTotalBiaya() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E6AFB).withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.account_balance_wallet_outlined,
                      color: Color(0xFF1E6AFB), size: 16),
                ),
                const SizedBox(width: 10),
                const Text('Total Biaya',
                    style: TextStyle(color: Colors.white, fontSize: 14)),
              ],
            ),
            Text(
              _formatRupiah(_totalBayar),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── ALAMAT TOKO + MAP ────────────────────────────────────────────────────────
  Widget _buildAlamatToko() {
    final lat = widget.latitudeToko ?? -7.0485;
    final lng = widget.longitudeToko ?? 110.4156;
    final position = LatLng(lat, lng);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel('Alamat toko'),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 160,
              child: GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: position,
                  zoom: 15,
                ),
                markers: {
                  Marker(
                    markerId: const MarkerId('toko'),
                    position: position,
                    infoWindow: InfoWindow(title: widget.namaToko),
                  ),
                },
                zoomControlsEnabled: false,
                myLocationButtonEnabled: false,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0A192F),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_on,
                    color: Color(0xFF1E6AFB), size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.alamatToko,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 13, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── TIPE ANTRIAN ─────────────────────────────────────────────────────────────
  Widget _buildTipeAntrian() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel('Tipe Antrian'),
          const SizedBox(height: 12),
          Row(
            children: [
              _tipeAntrianOption('regular', 'Regular', Icons.people_outline),
              const SizedBox(width: 10),
              _tipeAntrianOption('express', 'Express', Icons.flash_on),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tipeAntrianOption(String value, String label, IconData icon) {
    final isSelected = _tipeAntrian == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tipeAntrian = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF1E6AFB).withValues(alpha: 0.15)
                : const Color(0xFF0A192F),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF1E6AFB)
                  : Colors.white12,
            ),
          ),
          child: Column(
            children: [
              Icon(icon,
                  color: isSelected
                      ? const Color(0xFF1E6AFB)
                      : Colors.white38,
                  size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? const Color(0xFF1E6AFB) : Colors.white60,
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── METODE BAYAR ─────────────────────────────────────────────────────────────
  Widget _buildMetodeBayar() {
    final metodes = [
      {'value': 'transfer', 'label': 'Transfer Bank', 'icon': Icons.account_balance_outlined},
      {'value': 'qris', 'label': 'QRIS', 'icon': Icons.qr_code},
      {'value': 'tunai', 'label': 'Tunai', 'icon': Icons.payments_outlined},
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel('Metode Bayar'),
          const SizedBox(height: 12),
          ...metodes.map((m) {
            final isSelected = _metodeBayar == m['value'];
            return GestureDetector(
              onTap: () => setState(() => _metodeBayar = m['value'] as String),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF1E6AFB).withValues(alpha: 0.1)
                      : const Color(0xFF0A192F),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF1E6AFB)
                        : Colors.white12,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(m['icon'] as IconData,
                        color: isSelected
                            ? const Color(0xFF1E6AFB)
                            : Colors.white38,
                        size: 20),
                    const SizedBox(width: 12),
                    Text(
                      m['label'] as String,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white60,
                        fontSize: 14,
                      ),
                    ),
                    const Spacer(),
                    if (isSelected)
                      const Icon(Icons.check_circle,
                          color: Color(0xFF1E6AFB), size: 18),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ─── SECTION LABEL ────────────────────────────────────────────────────────────
  Widget _buildSectionLabel(String label) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ─── BOTTOM BUTTON ────────────────────────────────────────────────────────────
  Widget _buildBottomButton() {
    return Container(
      color: const Color(0xFF020C1B),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: _isLoading ? null : _beliProduk,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1E6AFB),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: _isLoading
              ? const CircularProgressIndicator(color: Colors.white)
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.shopping_cart_outlined,
                        color: Colors.white, size: 20),
                    const SizedBox(width: 10),
                    const Text(
                      'Beli Produk',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 1,
                      height: 20,
                      color: Colors.white30,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _formatRupiah(_totalBayar),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}