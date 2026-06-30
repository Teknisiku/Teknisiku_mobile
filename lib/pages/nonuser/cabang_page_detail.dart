import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:teknisiku/service/cabangdetail_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:teknisiku/utils/file_helper.dart';

class CabangPageDetail extends StatefulWidget {
  final String idCabang;
  const CabangPageDetail({super.key, required this.idCabang});

  @override
  State<CabangPageDetail> createState() => _CabangPageDetailState();
}

class _CabangPageDetailState extends State<CabangPageDetail> {
  final CabangDetailService _detailService = CabangDetailService();
  Map<String, dynamic>? _data;
  bool _isLoading = true;
  bool _isUploadingGambar = false;

  static const Color bgColor = Color(0xFF020C1B);
  static const Color cardColor = Color(0xFF0A192F);
  static const Color accentColor = Color(0xFFFF8C00);

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    final data = await _detailService.getDetailCabang(widget.idCabang);
    if (!mounted) return;
    setState(() {
      _data = data;
      _isLoading = false;
    });
  }

  // ── Helper: Format Rupiah, contoh hasil -> "Rp 1.500.000" ──
  String _formatRupiah(dynamic value) {
    final number = (value is num) ? value : (num.tryParse(value?.toString() ?? "0") ?? 0);
    final formatter = NumberFormat.decimalPattern('id_ID');
    return "Rp ${formatter.format(number)}";
  }

  // ── Helper: Parse "lat, lng" dari koordinat_gps (toleran terhadap spasi) ──
  LatLng? _parseKoordinat(String? koordinat) {
    if (koordinat == null || koordinat.trim().isEmpty) return null;
    final parts = koordinat.split(',');
    if (parts.length != 2) return null;
    final lat = double.tryParse(parts[0].trim());
    final lng = double.tryParse(parts[1].trim());
    if (lat == null || lng == null) return null;
    return LatLng(lat, lng);
  }

  Future<void> _openMaps(double lat, double lng) async {
    final uri = Uri.parse("https://www.google.com/maps/search/?api=1&query=$lat,$lng");
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tidak dapat membuka Google Maps")),
      );
    }
  }

  // ── Pilih gambar dari device (file_picker) lalu upload ke backend ──
  Future<void> _pickAndUploadGambar() async {
    if (_isUploadingGambar) return;

    try {
      final pickedFile = await FileHelper.pickImageWithValidation(context, ImageSource.gallery);

      if (pickedFile == null) return;

      final file = File(pickedFile.path);

      setState(() => _isUploadingGambar = true);

      final newUrl = await _detailService.updateGambarCabang(widget.idCabang, file);

      if (!mounted) return;

      if (newUrl != null) {
        setState(() {
          _data!['gambar'] = newUrl;
          _isUploadingGambar = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Gambar cabang berhasil diperbarui")),
        );
      } else {
        setState(() => _isUploadingGambar = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Gagal mengunggah gambar")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingGambar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Terjadi kesalahan: $e")),
      );
    }
  }

  void _showKriteriaDialog(bool hasTeknisi, bool hasCash, bool hasJam, bool hasProdukJasa) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Text("Kriteria Belum Terpenuhi", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Untuk mengaktifkan cabang ini, Anda harus memenuhi kriteria berikut:", style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 16),
              _buildChecklistItem("Minimal 1 teknisi aktif di cabang ini", hasTeknisi),
              _buildChecklistItem("Minimal 1 metode pembayaran aktif", hasCash),
              _buildChecklistItem("Minimal 1 jam operasional diatur", hasJam),
              _buildChecklistItem("Minimal 1 Produk ATAU 1 Jasa tersedia", hasProdukJasa),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Tutup", style: TextStyle(color: accentColor)),
            )
          ],
        );
      },
    );
  }

  Widget _buildChecklistItem(String title, bool isMet) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isMet ? Icons.check_circle : Icons.cancel,
            color: isMet ? Colors.green : Colors.red,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: isMet ? Colors.white : Colors.grey,
                decoration: isMet ? TextDecoration.lineThrough : TextDecoration.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: bgColor,
        body: Center(child: CircularProgressIndicator(color: accentColor)),
      );
    }

    if (_data == null) {
      return Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(backgroundColor: bgColor),
        body: const Center(
          child: Text("Gagal memuat detail", style: TextStyle(color: Colors.white)),
        ),
      );
    }

    final data = _data!;
    final koordinat = _parseKoordinat(data['koordinat_gps'] as String?);
    final List teknisiList = (data['teknisi'] as List?) ?? [];
    final int totalTeknisi = data['total_teknisi'] is int
        ? data['total_teknisi'] as int
        : teknisiList.length;
    final List reviews = (data['reviews'] as List?) ?? [];

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          data['nama_cabang'] ?? "Detail Cabang",
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: bgColor,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar Cabang (dengan overlay tombol edit)
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: data['gambar'] != null
                      ? Image.network(
                          data['gambar'],
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: 200,
                          errorBuilder: (context, error, stackTrace) => Container(
                            height: 200,
                            color: cardColor,
                            child: const Icon(Icons.broken_image, color: Colors.grey, size: 48),
                          ),
                        )
                      : Container(
                          height: 200,
                          width: double.infinity,
                          color: cardColor,
                          child: const Icon(Icons.image_outlined, color: Colors.grey, size: 48),
                        ),
                ),

                // Overlay loading saat upload berlangsung
                if (_isUploadingGambar)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(color: accentColor),
                      ),
                    ),
                  ),

                // Tombol edit gambar (pojok kanan bawah)
                Positioned(
                  bottom: 10,
                  right: 10,
                  child: Material(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(30),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(30),
                      onTap: _isUploadingGambar ? null : _pickAndUploadGambar,
                      child: const Padding(
                        padding: EdgeInsets.all(10),
                        child: Icon(Icons.edit, color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Informasi Dasar
            Text(
              data['nama_cabang'] ?? "",
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              data['alamat_lengkap'] ?? "-",
              style: const TextStyle(color: Colors.grey, fontSize: 16),
            ),
            const SizedBox(height: 16),

            // Switch Status Toko
            Container(
              decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(12)),
              child: SwitchListTile(
                title: const Text("Status Toko (Aktif/Non-Aktif)", style: TextStyle(color: Colors.white)),
                value: data['status_toko'] ?? false,
                activeColor: accentColor,
                onChanged: (val) async {
                  if (val == true) {
                    final kriteria = data['kriteria_aktif'] as Map<String, dynamic>?;
                    if (kriteria != null) {
                      bool hasTeknisi = kriteria['has_teknisi'] == true;
                      bool hasCash = kriteria['has_cash'] == true;
                      bool hasJam = kriteria['has_jam_operasional'] == true;
                      bool hasProdukJasa = kriteria['has_produk'] == true || kriteria['has_jasa'] == true;
                      
                      if (!hasTeknisi || !hasCash || !hasJam || !hasProdukJasa) {
                        _showKriteriaDialog(hasTeknisi, hasCash, hasJam, hasProdukJasa);
                        return;
                      }
                    }
                  }

                  bool success = await _detailService.updateStatusToko(widget.idCabang, val);
                  if (success) {
                    setState(() => data['status_toko'] = val);
                  } else {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Gagal memperbarui status toko")),
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 20),

            // Statistik (Penghasilan, Rating & Total Teknisi)
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    "Penghasilan",
                    _formatRupiah(data['total_penghasilan']),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard("Rating", "${data['rata_rata_skor'] ?? 0} ⭐"),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildStatCard("Total Teknisi", "$totalTeknisi orang", fullWidth: true),
            const SizedBox(height: 20),

            // Preview Alamat & Maps
            const Text("Alamat Toko", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.location_on, color: accentColor, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          data['alamat_lengkap'] ?? "-",
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                  if (koordinat != null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        height: 180,
                        width: double.infinity,
                        child: IgnorePointer(
                          // Preview saja, tap akan membuka Google Maps di luar app
                          child: FlutterMap(
                            options: MapOptions(
                              initialCenter: koordinat,
                              initialZoom: 15,
                              interactionOptions: const InteractionOptions(
                                flags: InteractiveFlag.none,
                              ),
                            ),
                            children: [
                              TileLayer(
                                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                userAgentPackageName: 'com.teknisiku.app',
                              ),
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: koordinat,
                                    width: 40,
                                    height: 40,
                                    child: const Icon(Icons.location_pin, color: Colors.red, size: 40),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _openMaps(koordinat.latitude, koordinat.longitude),
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: const Text("Buka di Google Maps"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ] else
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        "Koordinat lokasi belum tersedia",
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Daftar Teknisi
            Text(
              "Teknisi Cabang ($totalTeknisi)",
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (teknisiList.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text("Belum ada teknisi terdaftar di cabang ini", style: TextStyle(color: Colors.grey)),
              )
            else
              ...teknisiList.asMap().entries.map(
                (entry) => _buildTeknisiCard(entry.value as Map<String, dynamic>, entry.key),
              ),
            const SizedBox(height: 20),

            // Review Pelanggan
            const Text("Review Pelanggan", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            if (reviews.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text("Belum ada review untuk cabang ini", style: TextStyle(color: Colors.grey)),
              )
            else
              ...reviews.asMap().entries.map(
                (entry) => _buildReviewCard(entry.value as Map<String, dynamic>, entry.key),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, {bool fullWidth = false}) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTeknisiCard(Map<String, dynamic> t, int index) {
    final String nama = t['nama'] ?? "Teknisi";
    final String? foto = t['foto_profile'];
    final String? noTelp = t['no_telp'];
    final dynamic statusAktif = t['status_aktif'];
    final bool isAktif = statusAktif == true || statusAktif == 'true' || statusAktif == 1;
    final String idTeknisi = t['id_teknisi']?.toString() ?? index.toString();

    return Container(
      key: ValueKey('teknisi_$idTeknisi'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.grey.shade800,
            backgroundImage: (foto != null && foto.isNotEmpty) ? NetworkImage(foto) : null,
            child: (foto == null || foto.isEmpty)
                ? const Icon(Icons.person, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nama, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                if (noTelp != null && noTelp.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(noTelp, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  ),
              ],
            ),
          ),
          if (statusAktif != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isAktif ? accentColor.withOpacity(0.15) : Colors.grey.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                isAktif ? "Aktif" : "Non-Aktif",
                style: TextStyle(
                  color: isAktif ? accentColor : Colors.grey,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(Map<String, dynamic> r, int index) {
    final String user = r['user'] ?? "User";
    final String? fotoProfile = r['gambar_profile'];
    final String? comment = r['comment'];
    final num? skor = r['skor_review'] is num ? r['skor_review'] as num : null;
    final String? gambarReview = r['gambar_review'];
    final List layanan = (r['layanan'] as List?) ?? [];
    final List produk = (r['produk'] as List?) ?? [];

    return Container(
      key: ValueKey('review_$index'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: Colors.grey.shade800,
                backgroundImage: (fotoProfile != null && fotoProfile.isNotEmpty)
                    ? NetworkImage(fotoProfile)
                    : null,
                child: (fotoProfile == null || fotoProfile.isEmpty)
                    ? const Icon(Icons.person, color: Colors.white, size: 18)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    if (skor != null)
                      Row(
                        children: List.generate(5, (i) {
                          return Icon(
                            i < skor.round() ? Icons.star : Icons.star_border,
                            color: accentColor,
                            size: 14,
                          );
                        }),
                      ),
                  ],
                ),
              ),
              if (skor != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: skor > 2 ? accentColor : Colors.redAccent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    skor > 2 ? "Puas" : "Tidak Puas",
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          if (comment != null && comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(comment, style: const TextStyle(color: Colors.grey, fontSize: 14)),
          ],
          if (gambarReview != null && gambarReview.isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              key: ValueKey('review_image_$index'),
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                gambarReview,
                width: double.infinity,
                height: 160,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 160,
                  color: Colors.grey.shade900,
                  child: const Icon(Icons.broken_image, color: Colors.grey),
                ),
              ),
            ),
          ],
          if (layanan.isNotEmpty || produk.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ...layanan.map((l) => _buildTag(l.toString())),
                ...produk.map((p) => _buildTag(p.toString())),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
    );
  }
}