import 'package:flutter/material.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/pages/user/perangkat_saya_tambah.dart';

class DevicePickerModal extends StatefulWidget {
  final ScrollController scrollController;
  final Function(Map<String, dynamic>) onDeviceSelected;

  const DevicePickerModal({
    super.key,
    required this.scrollController,
    required this.onDeviceSelected,
  });

  @override
  State<DevicePickerModal> createState() => _DevicePickerModalState();
}

class _DevicePickerModalState extends State<DevicePickerModal> {
  final AuthService _authService = AuthService();
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _allDevices = [];
  List<dynamic> _filteredDevices = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDevices();
  }

  Future<void> _fetchDevices() async {
    setState(() => _isLoading = true);
    final devices = await _authService.getUserDevices();
    if (mounted) {
      setState(() {
        _allDevices = devices;
        _filteredDevices = devices;
        _isLoading = false;
      });
    }
  }

  void _filterDevices(String query) {
    setState(() {
      _filteredDevices = _allDevices.where((device) {
        final name = (device['nama'] ?? '').toString().toLowerCase();
        final merk = (device['merk'] ?? '').toString().toLowerCase();
        final model = (device['model'] ?? '').toString().toLowerCase();
        return name.contains(query.toLowerCase()) ||
            merk.contains(query.toLowerCase()) ||
            model.contains(query.toLowerCase());
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Color(0xFF0A192F),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Pilih Perangkat",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white54),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Search Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: _filterDevices,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: "Cari perangkat anda...",
                hintStyle: TextStyle(color: Colors.white38, fontSize: 14),
                border: InputBorder.none,
                icon: Icon(Icons.search, color: Colors.white38, size: 20),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Device List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00)))
                : _filteredDevices.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        controller: widget.scrollController,
                        itemCount: _filteredDevices.length,
                        itemBuilder: (context, index) {
                          final device = _filteredDevices[index];
                          return _buildDeviceItem(device);
                        },
                      ),
          ),

          const SizedBox(height: 16),
          
          // Add Device Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TambahPerangkatUtuhPage()),
                );
                if (result == true) {
                  _fetchDevices();
                }
              },
              icon: const Icon(Icons.add_circle_outline, size: 22),
              label: const Text("TAMBAH PERANGKAT BARU", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.0)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E6AFB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceItem(Map<String, dynamic> device) {
    final String name = device['nama'] ?? 'Perangkat Tanpa Nama';
    final String brand = device['merk'] ?? '-';
    final String model = device['model'] ?? '-';
    final String? image = device['foto_perangkat'];
    final String status = (device['status'] ?? 'normal').toString().toLowerCase();
    
    // Perangkat hanya bisa dipilih jika statusnya "normal" atau "selesai"
    final bool isSelectable = status == 'normal' || status == 'selesai';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: isSelectable 
          ? () {
              widget.onDeviceSelected(device);
              Navigator.pop(context, device);
            }
          : () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Perangkat ini sedang $status dan tidak dapat dipilih."),
                  backgroundColor: Colors.redAccent,
                ),
              );
            },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelectable ? Colors.white.withOpacity(0.03) : Colors.black38,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelectable ? Colors.white10 : Colors.redAccent.withOpacity(0.2)
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(8),
                  image: image != null
                      ? DecorationImage(image: NetworkImage(image), fit: BoxFit.cover)
                      : null,
                ),
                child: image == null
                    ? const Icon(Icons.laptop, color: Colors.white38)
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        color: isSelectable ? Colors.white : Colors.white38,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _buildStatusBadge(status),
                  ],
                ),
              ),
              if (isSelectable)
                const Icon(Icons.chevron_right, color: Colors.white24)
              else
                const Icon(Icons.lock_outline, color: Colors.redAccent, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color backgroundColor;
    Color textColor;
    String label;

    switch (status) {
      case "normal":
        backgroundColor = Colors.green.withOpacity(0.15);
        textColor = Colors.green;
        label = "Normal";
        break;
      case "menunggu":
      case "dalam antrian":
      case "dikerjakan":
        backgroundColor = const Color(0xFFFF8C00).withOpacity(0.15);
        textColor = const Color(0xFFFF8C00);
        label = "Sedang Diperbaiki";
        break;
      case "selesai":
        backgroundColor = const Color(0xFF1E6AFB).withOpacity(0.15);
        textColor = const Color(0xFF1E6AFB);
        label = "Selesai Servis";
        break;
      case "dibatalkan":
        backgroundColor = Colors.red.withOpacity(0.15);
        textColor = Colors.red;
        label = "Dibatalkan";
        break;
      default:
        backgroundColor = Colors.grey.withOpacity(0.15);
        textColor = Colors.grey;
        label = status.toUpperCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.devices_other, color: Colors.white10, size: 60),
          const SizedBox(height: 16),
          const Text(
            "Tidak ada perangkat ditemukan",
            style: TextStyle(color: Colors.white38),
          ),
          if (_searchController.text.isNotEmpty)
            TextButton(
              onPressed: () {
                _searchController.clear();
                _filterDevices('');
              },
              child: const Text("Hapus Pencarian", style: TextStyle(color: Color(0xFF1E6AFB))),
            ),
        ],
      ),
    );
  }
}
