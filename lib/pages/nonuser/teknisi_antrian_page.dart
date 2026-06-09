import 'package:flutter/material.dart';

class TeknisiAntrianPage extends StatefulWidget {
  const TeknisiAntrianPage({super.key});

  @override
  State<TeknisiAntrianPage> createState() => _TeknisiAntrianPageState();
}

class _TeknisiAntrianPageState extends State<TeknisiAntrianPage> {
  String _selectedFilter = "Semua";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF020C1B),
        title: const Text("Antrian Pekerjaan", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              // SEARCH BAR
              _buildSearchBar(),
              const SizedBox(height: 16),

              // FILTER TABS
              _buildFilterTabs(),
              const SizedBox(height: 20),

              // LIST ANTRIAN
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _buildJobCard(
                      name: "Ray Afkar",
                      date: "20 April 2026  22.30",
                      device: "Macbook Pro M4",
                      serviceType: "Express  < 1 Hari",
                      statusText: "Menunggu Antrian",
                      statusColor: const Color(0xFFFF8C00),
                      orderId: "#A1",
                    ),
                    const SizedBox(height: 12),
                    _buildJobCard(
                      name: "Cantika",
                      date: "20 April 2026  22.30",
                      device: "Lenovo Legion 5",
                      serviceType: "Regular",
                      statusText: "Menunggu Dikirim",
                      statusColor: Colors.yellow.shade700,
                      orderId: "#A2",
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: const TextField(
        style: TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: "Cari antrian disini...",
          hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
          prefixIcon: Icon(Icons.search, color: Colors.grey, size: 20),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildFilterTabs() {
    List<String> tabs = ["Semua", "Express", "Regular"];
    return Row(
      children: tabs.map((tab) {
        bool isSelected = _selectedFilter == tab;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedFilter = tab;
                });
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 38,
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF1E6AFB) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? Colors.transparent : Colors.white10,
                  ),
                ),
                child: Center(
                  child: Text(
                    tab,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.grey,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildJobCard({
    required String name,
    required String date,
    required String device,
    required String serviceType,
    required String statusText,
    required Color statusColor,
    required String orderId,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: Colors.white24,
            child: const Icon(Icons.person, color: Colors.white60),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                Text(date, style: const TextStyle(color: Colors.grey, fontSize: 11)),
                const SizedBox(height: 12),
                const Text("Jenis Perangkat", style: TextStyle(color: Colors.grey, fontSize: 11)),
                Text(device, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 14)),
                const SizedBox(height: 8),
                const Text("Jenis Layanan", style: TextStyle(color: Colors.grey, fontSize: 11)),
                Text(serviceType, style: const TextStyle(color: Color(0xFFFF8C00), fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(orderId, style: const TextStyle(color: Color(0xFFFF8C00), fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(statusText, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 16),
              const Text("Detail", style: TextStyle(color: Color(0xFF1E6AFB), fontSize: 12, fontWeight: FontWeight.bold))
            ],
          )
        ],
      ),
    );
  }
}
