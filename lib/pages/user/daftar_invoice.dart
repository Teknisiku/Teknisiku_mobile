import 'dart:async';
import 'package:flutter/material.dart';
import 'package:teknisiku/service/invoice_service.dart';
import 'package:teknisiku/pages/user/invoice_detail_page.dart';
import 'package:teknisiku/pages/user/cabang_detail.dart';
import 'package:url_launcher/url_launcher.dart';

class DaftarInvoicePage extends StatefulWidget {
  const DaftarInvoicePage({super.key});

  @override
  State<DaftarInvoicePage> createState() => _DaftarInvoicePageState();
}

class _DaftarInvoicePageState extends State<DaftarInvoicePage> {
  Future<List<Map<String, dynamic>>> _invoicesFuture = Future.value([]);
  String _selectedFilter = "Semua";
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  Timer? _debounceTimer;

  static const List<Map<String, String>> _filterSteps = [
    {'key': 'Semua', 'label': 'Semua'},
    {'key': 'menunggu', 'label': 'Menunggu'},
    {'key': 'menunggu verifikasi', 'label': 'Verifikasi'},
    {'key': 'dalam antrian', 'label': 'Antrian'},
    {'key': 'dikerjakan', 'label': 'Dikerjakan'},
    {'key': 'menunggu pembayaran', 'label': 'Pembayaran'},
    {'key': 'selesai', 'label': 'Selesai'},
  ];

  @override
  void initState() {
    super.initState();
    _refreshInvoices();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _refreshInvoices() {
    setState(() {
      _invoicesFuture = InvoiceService().getInvoices();
    });
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase().trim()) {
      case 'menunggu':
      case 'ditunggu':
        return const Color(0xFFFF8C00);
      case 'menunggu verifikasi':
        return const Color(0xFF1E6AFB);
      case 'dalam antrian':
        return const Color(0xFF5C6BC0);
      case 'dikerjakan':
        return const Color(0xFF1E6AFB);
      case 'menunggu pembayaran':
      case 'nilai jasa':
        return const Color(0xFFFF8C00);
      case 'selesai':
        return const Color(0xFF1A8C4E);
      default:
        return Colors.grey;
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase().trim()) {
      case 'menunggu':
      case 'ditunggu':
        return Icons.hourglass_empty;
      case 'menunggu verifikasi':
        return Icons.verified_user_outlined;
      case 'dalam antrian':
        return Icons.format_list_numbered;
      case 'dikerjakan':
        return Icons.build_outlined;
      case 'menunggu pembayaran':
      case 'nilai jasa':
        return Icons.payment_outlined;
      case 'selesai':
        return Icons.check_circle_outline;
      default:
        return Icons.receipt_long;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFFFF8C00),
          backgroundColor: const Color(0xFF020C1B),
          onRefresh: () async {
            _refreshInvoices();
            await _invoicesFuture;
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                _buildHeader(),
                const SizedBox(height: 16),
                _buildSearchBar(),
                const SizedBox(height: 12),
                _buildFilterSection(),
                const SizedBox(height: 8),
                _buildInvoiceList(),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        "Daftar Invoice",
        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 45,
        decoration: BoxDecoration(
          color: const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: TextField(
          controller: _searchController,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: "Cari invoice atau nama toko...",
            hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
            prefixIcon: const Icon(Icons.search, color: Colors.grey, size: 20),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, color: Colors.grey, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
          onChanged: (value) {
            _debounceTimer?.cancel();
            _debounceTimer = Timer(const Duration(milliseconds: 300), () {
              setState(() => _searchQuery = value);
            });
          },
        ),
      ),
    );
  }

  Widget _buildFilterSection() {
    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _filterSteps.length,
        itemBuilder: (context, index) {
          final filter = _filterSteps[index];
          bool isSelected = _selectedFilter == filter['key'];
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: InkWell(
              onTap: () => setState(() => _selectedFilter = filter['key']!),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF1E6AFB) : const Color(0xFF0A192F),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isSelected ? Colors.transparent : Colors.white12),
                ),
                child: Text(
                  filter['label']!,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.grey,
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInvoiceList() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _invoicesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.only(top: 80),
            child: Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00))),
          );
        }

        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return SizedBox(
            height: MediaQuery.of(context).size.height * 0.4,
            child: const Center(
              child: Text(
                "Belum ada riwayat transaksi",
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ),
          );
        }

        final invoices = snapshot.data!;

        final filteredInvoices = invoices.where((item) {
          final status = (item['status_servis'] ?? '').toString().toLowerCase().trim();
          if (_selectedFilter != "Semua" && status != _selectedFilter.toLowerCase().trim()) {
            return false;
          }
          if (_searchQuery.isNotEmpty) {
            final q = _searchQuery.toLowerCase();
            final cabang = item['cabang'] as Map<String, dynamic>?;
            final storeName = cabang?['nama_cabang'] ?? item['nama_cabang'] ?? '';
            final fullId = item['id_transaksi']?.toString() ?? '';
            final shortId = fullId.length > 7 ? fullId.substring(0, 7) : fullId;
            if (!storeName.toString().toLowerCase().contains(q) &&
                !shortId.toLowerCase().contains(q)) {
              return false;
            }
          }
          return true;
        }).toList();

        if (filteredInvoices.isEmpty) {
          return const Padding(
            padding: EdgeInsets.only(top: 60),
            child: Center(
              child: Text("Tidak ada invoice dengan filter ini", style: TextStyle(color: Colors.grey, fontSize: 13)),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: filteredInvoices.map((item) {
              final cabang = item['cabang'] as Map<String, dynamic>?;
              final String storeName = cabang?['nama_cabang'] ?? item['nama_cabang'] ?? 'Teknisiku Cabang';
              final String storeLocation = cabang?['alamat_lengkap'] ?? item['alamat_lengkap'] ?? '-';
              final String avatarUrl = cabang?['toko']?['logo_toko'] ?? cabang?['logo_toko'] ?? item['logo_toko'] ?? cabang?['logo_url'] ?? item['logo_url'] ?? '';
              final String fullId = item['id_transaksi']?.toString() ?? 'xxxxxx';
              final String invoiceId = fullId.length > 7 ? fullId.substring(0, 7) : fullId;
              final String deviceType = item['tipe_antrian'] ?? 'Perangkat';
              final String statusServis = item['status_servis'] ?? 'Ditunggu';
              final String createdAt = item['created_at']?.toString() ?? '';

              dynamic teknisiData = item['teknisi'];
              String? noTelp;
              if (teknisiData != null) {
                dynamic penggunaData = teknisiData['pengguna'];
                if (penggunaData is List && penggunaData.isNotEmpty) {
                  noTelp = penggunaData[0]['no_telp'];
                } else if (penggunaData is Map) {
                  noTelp = penggunaData['no_telp'];
                }
                noTelp ??= teknisiData['cabang']?['no_telp_cabang'];
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildInvoiceCard(
                  context: context,
                  invoiceCode: 'INV-$invoiceId',
                  storeName: storeName,
                  storeLocation: storeLocation,
                  deviceName: deviceType,
                  status: statusServis,
                  avatarUrl: avatarUrl,
                  idTransaksi: item['id_transaksi'].toString(),
                  noTelpTeknisi: noTelp,
                  idCabang: item['id_cabang']?.toString() ?? '',
                  createdAt: createdAt,
                  skorReview: item['skor_review'],
                  komentarReview: item['komentar_review'],
                  gambarReview: item['gambar_review'],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildInvoiceCard({
    required BuildContext context,
    required String invoiceCode,
    required String storeName,
    required String storeLocation,
    required String deviceName,
    required String status,
    required String avatarUrl,
    required String idTransaksi,
    String? noTelpTeknisi,
    String idCabang = '',
    String createdAt = '',
    dynamic skorReview,
    dynamic komentarReview,
    dynamic gambarReview,
  }) {
    final color = _statusColor(status);
    final icon = _statusIcon(status);

    String formattedDate = '';
    if (createdAt.isNotEmpty) {
      try {
        final dt = DateTime.parse(createdAt);
        final months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Ags', 'Sep', 'Okt', 'Nov', 'Des'];
        formattedDate = '${dt.day} ${months[dt.month - 1]} ${dt.year}';
      } catch (_) {
        formattedDate = createdAt;
      }
    }
    
    bool isSelesai = status.toLowerCase() == 'selesai';
    bool hasReviewed = skorReview != null || (komentarReview != null && komentarReview.toString().isNotEmpty) || (gambarReview != null && gambarReview.toString().isNotEmpty);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: Colors.white,
                  backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                  child: avatarUrl.isEmpty
                      ? const Icon(Icons.store, color: Color(0xFF0A192F), size: 20)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        storeName,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on, color: Colors.grey, size: 11),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              storeLocation,
                              style: const TextStyle(color: Colors.grey, fontSize: 10),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (formattedDate.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // const Icon(Icons.calendar_today, color: Colors.grey, size: 11),
                      const SizedBox(height: 2),
                      Text(
                        formattedDate,
                        style: const TextStyle(color: Colors.grey, fontSize: 9),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: color.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 14, color: color),
                      const SizedBox(width: 6),
                      Text(
                        status,
                        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                if (isSelesai)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: hasReviewed ? Colors.green.withValues(alpha: 0.12) : const Color(0xFFFF8C00).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: hasReviewed ? Colors.green.withValues(alpha: 0.25) : const Color(0xFFFF8C00).withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(hasReviewed ? Icons.check_circle : Icons.star_border, size: 14, color: hasReviewed ? Colors.green : const Color(0xFFFF8C00)),
                        const SizedBox(width: 6),
                        Text(
                          hasReviewed ? "Telah Direview" : "Belum Direview",
                          style: TextStyle(color: hasReviewed ? Colors.green : const Color(0xFFFF8C00), fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Colors.white10),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                const Icon(Icons.receipt, color: Colors.grey, size: 13),
                const SizedBox(width: 6),
                Text(
                  invoiceCode,
                  style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500),
                ),
                const Spacer(),
                const Icon(Icons.devices, color: Colors.grey, size: 13),
                const SizedBox(width: 6),
                Text(
                  deviceName,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => InvoiceDetailPage(idTransaksi: idTransaksi),
                          ),
                        );
                        if (mounted) _refreshInvoices();
                      },
                      icon: const Icon(Icons.description_outlined, size: 16),
                      label: const Text("Detail", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E6AFB),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ),
                if (isSelesai && !hasReviewed) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          // Arahkan ke halaman detail untuk melakukan review
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => InvoiceDetailPage(idTransaksi: idTransaksi),
                            ),
                          );
                          if (mounted) _refreshInvoices();
                        },
                        icon: const Icon(Icons.rate_review_outlined, size: 16),
                        label: const Text("Beri Ulasan", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF8C00),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ),
                ],
                if (!isSelesai && noTelpTeknisi != null) ...[
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 40,
                    child: ElevatedButton(
                      onPressed: () => _launchWhatsApp(noTelpTeknisi),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1A8C4E),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      child: const Icon(Icons.chat, size: 18),
                    ),
                  ),
                ],
                if (!isSelesai && idCabang.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 40,
                    child: ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CabangDetailPage(idCabang: idCabang),
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0A192F),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        side: const BorderSide(color: Colors.white12),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      child: const Icon(Icons.store, size: 18),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _launchWhatsApp(String phone) async {
    String formattedPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (formattedPhone.startsWith('0')) {
      formattedPhone = '62${formattedPhone.substring(1)}';
    }
    final url = "https://wa.me/$formattedPhone";
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal membuka WhatsApp: $e")),
        );
      }
    }
  }
}
