import 'package:flutter/material.dart';
import 'package:teknisiku/service/auth_service.dart';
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
        // <--- Diganti menjadi appBar (huruf 'B' besar)
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24),
            ),
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
                color: Colors.white,
                size: 16,
              ),
              onPressed: () => Navigator.pop(context),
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
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onPressed: () {},
          ),
        ],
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
              const Text(
                "Perangkat Anda",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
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
                        childAspectRatio:
                            0.70, // Disesuaikan agar muat komponen teks & badge status di bawah foto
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
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
        decoration: const InputDecoration(
          hintText: "Cari perangkat anda",
          hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
          prefixIcon: Icon(Icons.search, color: Colors.grey, size: 20),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 14),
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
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
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.white10,
                    image: imageUrl != null && imageUrl.isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(imageUrl),
                            fit: BoxFit
                                .cover, // Memaksa foto proporsional memenuhi kontainer tanpa distorsi
                          )
                        : null,
                  ),
                  child: imageUrl == null || imageUrl.isEmpty
                      ? const Icon(
                          Icons.computer_rounded,
                          color: Colors.grey,
                          size: 40,
                        )
                      : null,
                ),
                // Tombol Menu Tiga Titik bawaan dari sketsa mockup kamu
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => _showDeviceOptions(device),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.more_vert,
                        color: Colors.white,
                        size: 16,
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
              bottom: 12,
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
                const SizedBox(height: 2),
                Text(
                  "$merk $model".trim().isEmpty
                      ? "Spesifikasi tidak diisi"
                      : "$merk $model",
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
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
    return InkWell(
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
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF1E6AFB).withValues(alpha: 0.4),
            style: BorderStyle.solid,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: Color(0xFF0A192F),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 12),
            const Text(
              "Tambahkan Perangkat",
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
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
        backgroundColor = Colors.green.withValues(alpha: 0.15);
        textColor = Colors.green;
        label = "Normal"; 
        break;
      case "menunggu":
      case "dalam antrian":
      case "dikerjakan":
        backgroundColor = const Color(0xFFFF8C00).withValues(alpha: 0.15);
        textColor = const Color(0xFFFF8C00);
        label = "Sedang Diperbaiki";
        break;
      case "selesai":
        backgroundColor = const Color(0xFF1E6AFB).withValues(alpha: 0.15);
        textColor = const Color(0xFF1E6AFB);
        label = "Selesai Servis";
        break;
      case "dibatalkan":
        backgroundColor = Colors.red.withValues(alpha: 0.15);
        textColor = Colors.red;
        label = "Dibatalkan";
        break;
      default:
        backgroundColor = Colors.grey.withValues(alpha: 0.15);
        textColor = Colors.grey;
        label = status.toUpperCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // --- CONTEXT MENU PILIHAN AKSI (E.g. DELETE / UPDATE) ---
  void _showDeviceOptions(Map<String, dynamic> device) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0A192F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.white),
                title: const Text(
                  "Edit Perangkat",
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.redAccent),
                title: const Text(
                  "Hapus Perangkat",
                  style: TextStyle(color: Colors.redAccent),
                ),
                onTap: () {
                  Navigator.pop(context);
                  // Panggil route router.delete("/:id") dari devices.js kamu di sini
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
