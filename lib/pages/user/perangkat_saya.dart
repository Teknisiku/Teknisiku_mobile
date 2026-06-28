import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/perangkat_service.dart';
import 'package:teknisiku/pages/user/perangkat_saya_tambah.dart';

class PerangkatSayaPage extends StatefulWidget {
  const PerangkatSayaPage({super.key});

  @override
  State<PerangkatSayaPage> createState() => _PerangkatSayaPageState();
}

class _PerangkatSayaPageState extends State<PerangkatSayaPage> {
  final AuthService _authService = AuthService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20, top: 8, bottom: 8),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white12),
              color: const Color(0xFF0A192F),
            ),
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
                color: Colors.white,
                size: 14,
              ),
              onPressed: () => Navigator.pop(context),
              padding: EdgeInsets.zero,
            ),
          ),
        ),
        title: const Text(
          "Perangkat Saya",
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              _buildSearchBar(),
              const SizedBox(height: 24),
              const Row(
                children: [
                  Icon(
                    Icons.devices_other_rounded,
                    color: Color(0xFFFF8C00),
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    "Perangkat Anda",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: FutureBuilder<List<dynamic>>(
                  future: _authService.getUserDevices(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFFFF8C00),
                        ),
                      );
                    }

                    // Ambil list data asli dari Express, default kosong jika null
                    List<dynamic> devices = snapshot.data ?? [];

                    // Filter pencarian jika user mengetik di search bar
                    if (_searchQuery.isNotEmpty) {
                      devices = devices.where((device) {
                        final name = (device['nama'] ?? "")
                            .toString()
                            .toLowerCase();
                        final model = (device['model'] ?? "")
                            .toString()
                            .toLowerCase();
                        return name.contains(_searchQuery.toLowerCase()) ||
                            model.contains(_searchQuery.toLowerCase());
                      }).toList();
                    }

                    // Total item di Grid adalah jumlah data perangkat + 1 (untuk slot tombol Tambah Perangkat)
                    final totalItemCount = devices.length + 1;

                    return GridView.builder(
                      physics: const BouncingScrollPhysics(),
                      itemCount: totalItemCount,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: 0.70, // Disesuaikan agar muat komponen teks & badge status di bawah foto
                      ),
                      itemBuilder: (context, index) {
                        // Jika index berada di posisi paling akhir, render tombol "Tambahkan Perangkat"
                        if (index == devices.length) {
                          return _buildAddDeviceCard();
                        }

                        // Jika bukan index terakhir, dapatkan objek perangkat
                        final device = devices[index];
                        return GestureDetector(
                          onTap: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => TambahPerangkatUtuhPage(device: device),
                              ),
                            );

                            if (result == true) {
                              setState(() {
                                // Refresh list
                              });
                            }
                          },
                          child: _buildDeviceCard(device),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- SEARCH BAR WIDGET ---
  Widget _buildSearchBar() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
        decoration: InputDecoration(
          hintText: "Cari perangkat Anda...",
          hintStyle: const TextStyle(color: Colors.white30, fontSize: 14),
          prefixIcon: const Icon(Icons.search, color: Color(0xFFFF8C00), size: 20),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.white54, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = "";
                    });
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  // --- RESPONSIVE CARD DENGAN FOTO DARI STORAGE ---
  Widget _buildDeviceCard(Map<String, dynamic> device) {
    final String name = device['nama'] ?? "Unknown Device";
    final String merk = device['merk'] ?? "";
    final String model = device['model'] ?? "";
    final String? imageUrl = device['foto_perangkat'];
    final String status = (device['status'] ?? "normal")
        .toString()
        .toLowerCase();

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Bagian Atas: Gambar Flexibel + Tombol Opsi Kanan Atas
          Expanded(
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: const Color(0xFF020C1B).withOpacity(0.5),
                    image: imageUrl != null && imageUrl.isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(imageUrl),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: imageUrl == null || imageUrl.isEmpty
                      ? Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF1E6AFB).withOpacity(0.1),
                                const Color(0xFFFF8C00).withOpacity(0.05),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: const Icon(
                            Icons.computer_rounded,
                            color: Color(0xFF1E6AFB),
                            size: 40,
                          ),
                        )
                      : null,
                ),
                // Tombol Menu Tiga Titik bawaan dari sketsa mockup kamu
                Positioned(
                  top: 12,
                  right: 12,
                  child: GestureDetector(
                    onTap: () => _showDeviceOptions(device),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: const Icon(
                        Icons.more_vert,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Bagian Bawah: Informasi Detail Perangkat
          Padding(
            padding: const EdgeInsets.only(
              left: 12,
              right: 12,
              bottom: 14,
              top: 4,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatusBadge(status),
                const SizedBox(height: 8),
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  "$merk $model".trim().isEmpty
                      ? "Spesifikasi tidak diisi"
                      : "$merk $model",
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- TOMBOL TAMBAH PERANGKAT (SLOT TERAKHIR GRID) ---
  Widget _buildAddDeviceCard() {
    return CustomPaint(
      painter: DashedBorderPainter(
        color: const Color(0xFF1E6AFB).withOpacity(0.4),
        borderRadius: 18.0,
        strokeWidth: 1.5,
      ),
      child: InkWell(
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const TambahPerangkatUtuhPage(),
            ),
          );

          // Jika result true, berarti ada data baru yang ditambah, refresh UI
          if (result == true) {
            setState(() {
              // FutureBuilder akan menembak ulang API karena build() dipanggil kembali
            });
          }
        },
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A192F),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF1E6AFB).withOpacity(0.2)),
                ),
                child: const Icon(Icons.add, color: Color(0xFF1E6AFB), size: 28),
              ),
              const SizedBox(height: 14),
              const Text(
                "Tambah Perangkat",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- LOGIKA PEWARNAAN BADGE STATUS SESUAI MOCKUP ---
  Widget _buildStatusBadge(String status) {
    Color backgroundColor;
    Color textColor;
    String label;

    switch (status) {
      case "normal":
        backgroundColor = Colors.green.withOpacity(0.1);
        textColor = Colors.greenAccent;
        label = "Normal"; 
        break;
      case "menunggu":
      case "dalam antrian":
      case "dikerjakan":
        backgroundColor = const Color(0xFFFF8C00).withOpacity(0.1);
        textColor = const Color(0xFFFF9E22);
        label = "Sedang Diperbaiki";
        break;
      case "selesai":
        backgroundColor = const Color(0xFF1E6AFB).withOpacity(0.1);
        textColor = const Color(0xFF5393FF);
        label = "Selesai Servis";
        break;
      case "dibatalkan":
        backgroundColor = Colors.red.withOpacity(0.1);
        textColor = Colors.redAccent;
        label = "Dibatalkan";
        break;
      default:
        backgroundColor = Colors.grey.withOpacity(0.1);
        textColor = Colors.grey;
        label = status.toUpperCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: textColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // --- CONTEXT MENU PILIHAN AKSI (E.g. DELETE / UPDATE) ---
  void _showDeviceOptions(Map<String, dynamic> device) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0A192F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Text(
                  device['nama'] ?? "Opsi Perangkat",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              const Divider(color: Colors.white10, height: 1),
              ListTile(
                leading: const Icon(Icons.edit_rounded, color: Color(0xFF1E6AFB)),
                title: const Text(
                  "Edit Perangkat",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => TambahPerangkatUtuhPage(device: device),
                    ),
                  ).then((result) {
                    if (result == true) {
                      setState(() {});
                    }
                  });
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                title: const Text(
                  "Hapus Perangkat",
                  style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w500),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  // Trigger delete dialog via TambahPerangkatUtuhPage's static / service helper or simple state reload after navigate logic
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: const Color(0xFF0A192F),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      title: const Text("Hapus Perangkat", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      content: const Text("Apakah Anda yakin ingin menghapus perangkat ini?",
                          style: TextStyle(color: Colors.white70)),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text("Batal", style: TextStyle(color: Colors.grey))),
                        TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text("Hapus", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))),
                      ],
                    ),
                  );

                  if (confirm == true) {
                    final success = await PerangkatService().deleteDevice(device['id_perangkat'].toString());
                    if (success && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Perangkat berhasil dihapus")),
                      );
                      setState(() {});
                    }
                  }
                },
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }
}

class DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;
  final double dash;
  final double borderRadius;

  DashedBorderPainter({
    required this.color,
    this.strokeWidth = 1.5,
    this.gap = 4.0,
    this.dash = 6.0,
    this.borderRadius = 16.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final RRect rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(borderRadius),
    );

    final Path path = Path()..addRRect(rrect);
    final Path dashPath = Path();

    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        dashPath.addPath(
          metric.extractPath(distance, distance + dash),
          Offset.zero,
        );
        distance += dash + gap;
      }
    }
    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(covariant DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.gap != gap ||
        oldDelegate.dash != dash ||
        oldDelegate.borderRadius != borderRadius;
  }
}

