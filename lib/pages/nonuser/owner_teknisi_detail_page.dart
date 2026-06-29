import 'package:flutter/material.dart';
import 'package:teknisiku/service/teknisi_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:teknisiku/service/notification_service.dart';

class OwnerTeknisiDetailPage extends StatefulWidget {
  final dynamic teknisi;
  const OwnerTeknisiDetailPage({super.key, required this.teknisi});

  @override
  State<OwnerTeknisiDetailPage> createState() => _OwnerTeknisiDetailPageState();
}

class _OwnerTeknisiDetailPageState extends State<OwnerTeknisiDetailPage> {
  final TeknisiService _teknisiService = TeknisiService();
  late bool _isAktif;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _isAktif = widget.teknisi['status_aktif'] == true;
  }

  Future<void> _toggleStatus(bool value) async {
    setState(() => _isProcessing = true);
    final success = await _teknisiService.updateTeknisi(
      widget.teknisi['id_teknisi'].toString(),
      {'status_aktif': value},
    );

    if (mounted) {
      setState(() {
        _isProcessing = false;
        if (success) _isAktif = value;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? "Status berhasil diperbarui" : "Gagal memperbarui status"),
          backgroundColor: success ? Colors.green : Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _fireTeknisi() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        title: const Text("Keluarkan Teknisi", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text("Apakah Anda yakin ingin mengeluarkan teknisi ini? Role pengguna akan dikembalikan menjadi user biasa.", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Batal", style: TextStyle(color: Colors.grey))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Keluarkan", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isProcessing = true);
      final success = await _teknisiService.deleteTeknisi(widget.teknisi['id_teknisi'].toString());
      
      if (mounted) {
        setState(() => _isProcessing = false);
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Teknisi berhasil dikeluarkan"), backgroundColor: Colors.green));
          Navigator.pop(context, true); // Pop with success result
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal mengeluarkan teknisi"), backgroundColor: Colors.redAccent));
        }
      }
    }
  }

  Future<void> _approve() async {
    setState(() => _isProcessing = true);
    final success = await _teknisiService.approveTeknisi(widget.teknisi['id_teknisi'].toString());
    
    if (success) {
      final String? techUserId = widget.teknisi['id_user']?.toString() ?? 
                                 widget.teknisi['pengguna']?['id_user']?.toString() ?? 
                                 widget.teknisi['_pengguna']?['id_user']?.toString();
      if (techUserId != null && techUserId.isNotEmpty) {
        NotificationService().sendNotification(
          idUser: techUserId,
          title: "Pengajuan Kemitraan Disetujui",
          body: "Selamat! Pengajuan kemitraan teknisi Anda di cabang ${widget.teknisi['cabang']?['nama_cabang'] ?? widget.teknisi['_cabang']?['nama_cabang'] ?? 'mitra'} telah disetujui.",
          type: "persetujuan_owner",
          relationId: widget.teknisi['id_teknisi'].toString(),
        );
      }
    }

    if (mounted) {
      setState(() => _isProcessing = false);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Teknisi disetujui!"), backgroundColor: Colors.green));
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal menyetujui teknisi"), backgroundColor: Colors.redAccent));
      }
    }
  }

  Future<void> _reject() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        title: const Text("Tolak Pengajuan", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text("Apakah Anda yakin ingin menolak pengajuan teknisi ini?", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Batal", style: TextStyle(color: Colors.grey))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Tolak", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isProcessing = true);
      final success = await _teknisiService.rejectTeknisi(widget.teknisi['id_teknisi'].toString());
      
      if (success) {
        final String? techUserId = widget.teknisi['id_user']?.toString() ?? 
                                   widget.teknisi['pengguna']?['id_user']?.toString() ?? 
                                   widget.teknisi['_pengguna']?['id_user']?.toString();
        if (techUserId != null && techUserId.isNotEmpty) {
          NotificationService().sendNotification(
            idUser: techUserId,
            title: "Pengajuan Kemitraan Ditolak",
            body: "Mohon maaf, pengajuan kemitraan teknisi Anda di cabang ${widget.teknisi['cabang']?['nama_cabang'] ?? widget.teknisi['_cabang']?['nama_cabang'] ?? 'mitra'} ditolak oleh owner.",
            type: "persetujuan_owner",
            relationId: widget.teknisi['id_teknisi'].toString(),
          );
        }
      }

      if (mounted) {
        setState(() => _isProcessing = false);
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Pengajuan ditolak"), backgroundColor: Colors.green));
          Navigator.pop(context, true);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal menolak pengajuan"), backgroundColor: Colors.redAccent));
        }
      }
    }
  }

  void _openDocument(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal membuka dokumen")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pengguna = widget.teknisi['pengguna'] ?? {};
    final cabang = widget.teknisi['cabang'] ?? {};
    
    const Color primaryBg = Color(0xFF020C1B);
    const Color secondaryBg = Color(0xFF0A192F);
    const Color accentBlue = Color(0xFF1E6AFB);
    const Color accentOrange = Color(0xFFFF8C00);

    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Detail Teknisi", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.chevron_left, color: Colors.white), onPressed: () => Navigator.pop(context)),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. PROFILE HEADER
                Center(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: accentOrange.withOpacity(0.1),
                        backgroundImage: pengguna['gambar_profile'] != null ? NetworkImage(pengguna['gambar_profile']) : null,
                        child: pengguna['gambar_profile'] == null ? const Icon(Icons.person, size: 50, color: accentOrange) : null,
                      ),
                      const SizedBox(height: 16),
                      Text(pengguna['nama'] ?? "-", style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(pengguna['email'] ?? "-", style: const TextStyle(color: Colors.white54, fontSize: 14)),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: accentBlue.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                        child: Text(cabang['nama_cabang'] ?? "Tanpa Cabang", style: const TextStyle(color: accentBlue, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // 2. STATUS TOGGLE ATAU PERSETUJUAN
                _buildSectionHeader("Manajemen Status"),
                if (widget.teknisi['status_aktif'] == null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: secondaryBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white10)),
                    child: Column(
                      children: [
                        const Text("Teknisi ini sedang menunggu persetujuan Anda.", style: TextStyle(color: Colors.white70, fontSize: 13), textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _isProcessing ? null : _reject,
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  side: const BorderSide(color: Colors.redAccent),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: const Text("Tolak", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _isProcessing ? null : _approve,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: const Text("Setujui", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: secondaryBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white10)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Status Aktif", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            Text(_isAktif ? "Dapat menerima pekerjaan" : "Sedang tidak aktif", style: const TextStyle(color: Colors.white38, fontSize: 12)),
                          ],
                        ),
                        Switch(
                          value: _isAktif,
                          onChanged: _isProcessing ? null : _toggleStatus,
                          activeColor: accentOrange,
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),

                // 3. PERSONAL INFO
                _buildSectionHeader("Informasi Kontak"),
                _buildInfoRow(Icons.phone_iphone_rounded, "Nomor Telepon", pengguna['no_telp'] ?? "-"),
                _buildInfoRow(Icons.description_rounded, "Keahlian", widget.teknisi['deskripsi'] ?? "Tidak ada deskripsi"),
                const SizedBox(height: 24),

                // 4. DOCUMENTS
                _buildSectionHeader("Dokumen Legalitas"),
                _buildDocCard("Ijazah Terakhir", widget.teknisi['ijazah']),
                _buildDocCard("Sertifikat Keahlian", widget.teknisi['sertifikat']),
                _buildDocCard("KTP (Kartu Tanda Penduduk)", widget.teknisi['ktp']),
                
                if (widget.teknisi['status_aktif'] != null) ...[
                  const SizedBox(height: 40),

                  // 5. FIRE BUTTON
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: _isProcessing ? null : _fireTeknisi,
                      icon: const Icon(Icons.person_remove_rounded, color: Colors.redAccent),
                      label: const Text("Keluarkan Teknisi", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Colors.redAccent, width: 1.5)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ],
            ),
          ),
          if (_isProcessing)
            Container(
              color: Colors.black26,
              child: const Center(child: CircularProgressIndicator(color: accentOrange)),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        title.toUpperCase(), 
        style: const TextStyle(
          color: Colors.white70, 
          fontSize: 11, 
          fontWeight: FontWeight.bold, 
          letterSpacing: 1.2
        )
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF0A192F), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.05))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF1E6AFB), size: 20),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(color: Colors.white, fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocCard(String label, String? url) {
    final bool hasUrl = url != null && url.isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: hasUrl ? () => _openDocument(url) : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF0A192F), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white10)),
          child: Row(
            children: [
              const Icon(Icons.file_present_rounded, color: Color(0xFFFF8C00)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 13)),
                    Text(hasUrl ? "Ketuk untuk melihat dokumen" : "Dokumen tidak tersedia", style: const TextStyle(color: Colors.white38, fontSize: 11)),
                  ],
                ),
              ),
              if (hasUrl) const Icon(Icons.open_in_new_rounded, color: Colors.white24, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
