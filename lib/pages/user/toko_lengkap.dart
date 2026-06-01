import 'package:flutter/material.dart';
import '../../service/toko_lengkap_service.dart';

class TokoLengkapPage extends StatefulWidget {
  const TokoLengkapPage({super.key});

  @override
  State<TokoLengkapPage> createState() => _TokoLengkapPageState();
}

class _TokoLengkapPageState extends State<TokoLengkapPage> {
  final TokoLengkapService _service = TokoLengkapService();

  String selectedFilter = "Terdekat";

  final List<String> filterOptions = [
    "Terdekat",
    "Populer",
    "Terbaik",
    "Termurah",
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),

            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _service.getAllCabang(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final cabangList = snapshot.data ?? [];

                  return SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Cari brand laptop anda",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 14),

                          _buildBrandGrid(),

                          const SizedBox(height: 18),

                          _buildSearchBar(),

                          const SizedBox(height: 14),

                          _buildFilterChips(),

                          const SizedBox(height: 20),

                          const Text(
                            "Daftar Toko",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 16),

                          ListView.builder(
                            shrinkWrap: true,
                            physics:
                                const NeverScrollableScrollPhysics(),
                            itemCount: cabangList.length,
                            itemBuilder: (context, index) {
                              final cabang = cabangList[index];

                              return _buildCabangCard(cabang);
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const CircleAvatar(
              backgroundColor: Color(0xFF0A192F),
              child: Icon(
                Icons.arrow_back_ios_new,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            "Halaman Toko",
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const TextField(
        style: TextStyle(color: Colors.white),
        decoration: InputDecoration(
          border: InputBorder.none,
          prefixIcon: Icon(Icons.search, color: Colors.grey),
          hintText: "Cari toko disini atau toko disini",
          hintStyle: TextStyle(color: Colors.grey),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filterOptions.map((filter) {
          final selected = selectedFilter == filter;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  selectedFilter = filter;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFF1E6AFB)
                      : const Color(0xFF0A192F),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  filter,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBrandGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 0.9,
      children: List.generate(9, (index) {
        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0A192F),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Center(
            child: Text(
              "Lenovo",
              style: TextStyle(color: Colors.white),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildCabangCard(Map<String, dynamic> cabang) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFF1E6AFB),
          child: Icon(Icons.store, color: Colors.white),
        ),
        title: Text(
          cabang['nama_cabang'] ?? "Cabang",
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          cabang['alamat_lengkap'] ?? "-",
          style: const TextStyle(color: Colors.grey),
        ),
      ),
    );
  }
}