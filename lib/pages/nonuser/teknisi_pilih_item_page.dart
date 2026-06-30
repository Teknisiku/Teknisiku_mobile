import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:teknisiku/service/teknisi_transaksi_service.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/teknisi_service.dart';

class TeknisiPilihItemPage extends StatefulWidget {
  const TeknisiPilihItemPage({super.key});

  @override
  State<TeknisiPilihItemPage> createState() => _TeknisiPilihItemPageState();
}

class _TeknisiPilihItemPageState extends State<TeknisiPilihItemPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TeknisiTransaksiService _service = TeknisiTransaksiService();
  final TeknisiService _teknisiService = TeknisiService();

  List<dynamic> _katalogJasa = [];
  List<dynamic> _katalogProduk = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchKatalog();
  }

  // FIX: sebelumnya langsung getKatalogJasa()/getKatalogProduk() tanpa
  // filter id_cabang sama sekali (selalu get all, lintas cabang).
  // Sekarang: ambil id_cabang lewat TeknisiService.getDetailTeknisi(id_user),
  // lalu fetch katalog jasa & produk dengan filter id_cabang tersebut.
  // Untuk produk, backend juga difilter status_produk = 'aktif' secara
  // default lewat service (lihat getKatalogProduk).
  Future<void> _fetchKatalog() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // FIX: currentUserProfile (hasil /auth/login) ternyata HANYA berisi
      // field tabel `pengguna` murni (id_user, nama, email, no_telp,
      // is_verified, gambar_profile) — TIDAK ada id_cabang/id_teknisi sama
      // sekali. Jadi kita pakai TeknisiService.getDetailTeknisi() yang
      // sudah ada di proyek ini dan terbukti berhasil resolve id_cabang:
      // method itu menerima id_user sebagai parameter dan punya fallback
      // query Supabase `eq('id_user', idTeknisi)` saat pencarian by
      // id_teknisi tidak ketemu.
      final idUser = AuthService.currentUserProfile?['id_user']?.toString();
      if (idUser == null || idUser.isEmpty) {
        setState(() {
          _isLoading = false;
          _errorMessage = "Sesi tidak valid. Silakan login ulang.";
        });
        return;
      }

      final detailTeknisi = await _teknisiService.getDetailTeknisi(idUser);
      final String? idCabang = detailTeknisi?['id_cabang']?.toString();

      if (idCabang == null || idCabang.isEmpty) {
        setState(() {
          _isLoading = false;
          _errorMessage = "Cabang teknisi tidak ditemukan.";
        });
        return;
      }

      final jasa = await _service.getKatalogJasa(idCabang: idCabang);
      final produk = await _service.getKatalogProduk(
        idCabang: idCabang,
        statusProduk: 'aktif',
      );

      setState(() {
        _katalogJasa = jasa;
        _katalogProduk = produk;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = "Gagal memuat katalog. Silakan coba lagi.";
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF020C1B),
        title: const Text("Pilih Item & Layanan", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFFF8C00),
          labelColor: const Color(0xFFFF8C00),
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: "Produk"),
            Tab(text: "Jasa"),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00)))
          : _errorMessage != null
              ? Center(
                  child: Text(_errorMessage!, style: const TextStyle(color: Colors.grey)),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildList(_katalogProduk, isProduk: true),
                    _buildList(_katalogJasa, isProduk: false),
                  ],
                ),
    );
  }

  // FIX: format angka harga jadi format Rupiah yang benar,
  // contoh: 150000 -> "Rp 150.000". Sebelumnya harga ditampilkan mentah
  // dari API tanpa pemisah ribuan (mis. "Rp 150000").
  // Pakai NumberFormat dari package intl (sudah ada di pubspec.yaml),
  // dengan decimalDigits: 0 supaya tidak muncul ",00" di belakang.
  String _formatRupiah(String rawValue) {
    final cleanValue = rawValue.split('.').first.replaceAll(RegExp(r'[^0-9]'), '');
    final number = int.tryParse(cleanValue) ?? 0;
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(number);
  }

  Widget _buildList(List<dynamic> items, {required bool isProduk}) {
    if (items.isEmpty) {
      return const Center(child: Text("Katalog kosong", style: TextStyle(color: Colors.grey)));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final String name = (isProduk ? item['nama_produk'] : item['nama_layanan'])?.toString() ?? "-";
        final String price = item['estimasi_harga']?.toString() ?? "0";

        // FIX (BARU): ambil URL gambar.
        // - Produk: kolom 'gambar' adalah gambar utama (cover). Backend
        //   katalogProduk.js juga mengirim 'sub_gambar' (array semua gambar
        //   relasi), tapi untuk list item di sini cukup tampilkan gambar
        //   utama saja.
        // - Jasa: kolom 'gambar' juga single image (upload via multer.single
        //   di katalogJasa.js).
        final String? gambarUrl = item['gambar']?.toString();
        final bool hasGambar = gambarUrl != null && gambarUrl.isNotEmpty;

        // FIX: hitung apakah item produk boleh dipilih.
        // - stok harus > 0
        // - status_produk harus 'aktif'
        // Jasa selalu bisa dipilih (tidak ada konsep stok untuk jasa).
        final int stok = isProduk ? (int.tryParse(item['stok']?.toString() ?? '0') ?? 0) : 0;
        final String statusProduk = (item['status_produk']?.toString() ?? '').toLowerCase();
        final bool isOutOfStock = isProduk && stok <= 0;
        final bool isNonAktif = isProduk && statusProduk != 'aktif';
        final bool isDisabled = isProduk && (isOutOfStock || isNonAktif);

        return GestureDetector(
          // FIX: item yang disabled tidak akan memanggil Navigator.pop,
          // sehingga tidak bisa ditambahkan ke transaksi.
          onTap: isDisabled
              ? null
              : () => Navigator.pop(context, {'type': isProduk ? 'produk' : 'jasa', 'data': item}),
          child: Opacity(
            // FIX: beri indikasi visual jelas untuk item yang tidak bisa dipilih.
            opacity: isDisabled ? 0.4 : 1.0,
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0A192F),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                children: [
                  // FIX (BARU): tampilkan gambar produk/jasa sebagai
                  // thumbnail. Jika gambar tidak ada atau gagal dimuat,
                  // fallback ke ikon seperti sebelumnya.
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: hasGambar
                        ? Image.network(
                            gambarUrl!,
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return Container(
                                width: 56,
                                height: 56,
                                color: Colors.white.withOpacity(0.05),
                                child: const Center(
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Color(0xFFFF8C00),
                                    ),
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 56,
                                height: 56,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  isProduk ? Icons.memory : Icons.settings_suggest,
                                  color: const Color(0xFFFF8C00),
                                  size: 24,
                                ),
                              );
                            },
                          )
                        : Container(
                            width: 56,
                            height: 56,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isProduk ? Icons.memory : Icons.settings_suggest,
                              color: const Color(0xFFFF8C00),
                              size: 24,
                            ),
                          ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 4),
                        Text(
                          isProduk ? "Stok: $stok" : "Layanan Servis",
                          style: const TextStyle(color: Colors.grey, fontSize: 11),
                        ),
                        // FIX: tampilkan alasan kenapa item tidak bisa dipilih.
                        if (isDisabled) ...[
                          const SizedBox(height: 4),
                          Text(
                            isNonAktif ? "Tidak aktif" : "Stok habis",
                            style: const TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Text(_formatRupiah(price), style: const TextStyle(color: Color(0xFFFF8C00), fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                  ),
                  Icon(
                    isDisabled ? Icons.block : Icons.add_circle_outline,
                    color: isDisabled ? Colors.grey : const Color(0xFFFF8C00),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}