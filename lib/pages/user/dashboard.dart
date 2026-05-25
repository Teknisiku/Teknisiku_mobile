import 'package:flutter/material.dart';
import 'package:teknisiku/service/dashboard_service.dart';
import 'package:teknisiku/pages/user/detail_toko_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final DashboardService _dashboardService = DashboardService();
  String _selectedFilter = "Terdekat";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  _buildHeader(),
                  const SizedBox(height: 24),
                  _buildSearchBar(),
                  const SizedBox(height: 16),
                  _buildFilterSection(),
                  const SizedBox(height: 28),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildSectionTitle("Cari Cabang"),
                  ),
                  const SizedBox(height: 16),
                  _buildHorizontalBranches(),

                  const SizedBox(height: 28),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildSectionTitle("Untuk Anda"),
                  ),
                  const SizedBox(height: 16),
                  _buildVerticalShopGrid(),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── HEADER ──────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: FutureBuilder<Map<String, dynamic>?>(
        future: _dashboardService.getUserProfile(),
        builder: (context, snapshot) {
          String name = "Memuat...";
          String? avatarUrl;

          if (snapshot.connectionState == ConnectionState.done) {
            if (snapshot.hasData && snapshot.data != null) {
              name =
                  snapshot.data!['nama'] ??
                  snapshot.data!['nama_lengkap'] ??
                  "Tanpa Nama";
              avatarUrl = snapshot.data!['gambar_profile'];
            }
          }

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: const Color(0xFF1E6AFB),
                    backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty)
                        ? NetworkImage(avatarUrl)
                        : null,
                    child: (avatarUrl == null || avatarUrl.isEmpty)
                        ? const Icon(Icons.person, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Selamat Pagi,",
                        style: TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                      Text(
                        name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Icon(
                Icons.notifications_active_outlined,
                color: Color(0xFFFF8C00),
                size: 24,
              ),
            ],
          );
        },
      ),
    );
  }

  // ─── SEARCH BAR ──────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 45,
        decoration: BoxDecoration(
          color: const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const TextField(
          style: TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: "Cari toko disini...",
            hintStyle: TextStyle(color: Colors.grey, fontSize: 13),
            prefixIcon: Icon(Icons.search, color: Colors.grey, size: 20),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }

  // ─── FILTER SECTION ──────────────────────────────────────────────────────────
  Widget _buildFilterSection() {
    List<String> filters = ["Terdekat", "Populer", "Terbaik", "Termurah"];
    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: filters.length,
        itemBuilder: (context, index) {
          bool isSelected = _selectedFilter == filters[index];
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: InkWell(
              onTap: () => setState(() => _selectedFilter = filters[index]),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF1E6AFB)
                      : const Color(0xFF0A192F),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? Colors.transparent : Colors.white12,
                  ),
                ),
                child: Text(
                  filters[index],
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.grey,
                    fontSize: 12,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── VERTICAL GRID "Untuk Anda" ──────────────────────────────────────────────
  Widget _buildVerticalShopGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _dashboardService.getNearbyBranches(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final branches = snapshot.data ?? [];

          if (branches.isEmpty) {
            return const Center(
              child: Text(
                "Tidak ada cabang tersedia",
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: branches.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 0.73,
            ),
            itemBuilder: (context, index) {
              final item = branches[index];
              return _buildShopCard(
                cabangId: item['id']?.toString() ?? '',
                name: item['nama_cabang'] ?? "Unknown",
                rating: "4.5",
                imageUrl: item['gambar'],
                address: item['alamat_lengkap'] ?? "-",
              );
            },
          );
        },
      ),
    );
  }

  // ─── SHOP CARD (dengan navigasi) ─────────────────────────────────────────────
  Widget _buildShopCard({
    required String cabangId,
    required String name,
    required String rating,
    String? imageUrl,
    required String address,
  }) {
    return GestureDetector(
      // ✅ NAVIGASI KE DETAIL TOKO
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetailTokoPage(
              cabangId: cabangId,
              cabangNama: name,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0A192F),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  image: imageUrl != null
                      ? DecorationImage(
                          image: NetworkImage(imageUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                  color: Colors.white10,
                ),
                child: imageUrl == null
                    ? const Icon(Icons.image_outlined, color: Colors.grey)
                    : null,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(
                left: 10,
                right: 10,
                bottom: 12,
                top: 4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    "Hardware & Upgrade",
                    style: TextStyle(color: Colors.grey, fontSize: 10),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        color: Color(0xFFFF8C00),
                        size: 15,
                      ),
                      Text(
                        " $rating",
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.location_on,
                          color: Colors.grey, size: 12),
                      const SizedBox(width: 2),
                      const Text(
                        "1 km",
                        style: TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── SECTION TITLE ───────────────────────────────────────────────────────────
  Widget _buildSectionTitle(String title) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const Text(
          "Lihat Semua",
          style: TextStyle(color: Color(0xFF1E6AFB), fontSize: 11),
        ),
      ],
    );
  }

  // ─── HORIZONTAL BRANCHES "Cari Cabang" ───────────────────────────────────────
  Widget _buildHorizontalBranches() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _dashboardService.getNearbyBranches(),
      builder: (context, snapshot) {
        // Fallback ke dummy jika API belum siap
        final branches = snapshot.data ?? [];

        final List<Map<String, String>> items = branches.isNotEmpty
            ? branches
                .map((b) => {
                      'id': b['id']?.toString() ?? '',
                      'title': b['nama_cabang']?.toString() ?? 'Service Center',
                      'loc': b['kota']?.toString() ?? '-',
                    })
                .toList()
            : [
                {'id': '', 'title': 'HP Service Center', 'loc': 'Semarang'},
                {'id': '', 'title': 'ASUS Service', 'loc': 'Tembalang'},
              ];

        return SizedBox(
          height: 160,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 20),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return _buildHeroCard(
                cabangId: item['id'] ?? '',
                title: item['title'] ?? '',
                loc: item['loc'] ?? '',
              );
            },
          ),
        );
      },
    );
  }

  // ─── HERO CARD (dengan navigasi) ─────────────────────────────────────────────
  Widget _buildHeroCard({
    required String cabangId,
    required String title,
    required String loc,
  }) {
    return GestureDetector(
      // ✅ NAVIGASI KE DETAIL TOKO
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetailTokoPage(
              cabangId: cabangId,
              cabangNama: title,
            ),
          ),
        );
      },
      child: Container(
        width: 260,
        margin: const EdgeInsets.only(right: 15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          image: const DecorationImage(
            image: NetworkImage(
              'https://images.unsplash.com/photo-1593642632823-8f785ba67e45?q=80&w=500',
            ),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                Colors.black.withValues(alpha: 0.8),
                Colors.black.withValues(alpha: 0.1),
              ],
            ),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              Text(
                loc,
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () {
                  // ✅ Tombol juga navigasi ke detail
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DetailTokoPage(
                        cabangId: cabangId,
                        cabangNama: title,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E6AFB),
                  minimumSize: const Size(100, 32),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  "Pelajari lebih lanjut",
                  style: TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}