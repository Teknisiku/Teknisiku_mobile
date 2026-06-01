import 'package:flutter/material.dart';
import '../../service/toko_lengkap_service.dart'; // <-- Ini path import yang sudah diperbaiki

class TokoLengkapPage extends StatefulWidget {
  const TokoLengkapPage({super.key});

  @override
  State<TokoLengkapPage> createState() => _TokoLengkapPageState();
}

class _TokoLengkapPageState extends State<TokoLengkapPage> {
  final TokoLengkapService _service = TokoLengkapService();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _brands = [];
  List<Map<String, dynamic>> _tokoList = [];
  bool _isLoading = true;
  String _activeFilter = 'Terdekat';
  String? _selectedBrandId;

  // ─── WARNA UTAMA APLIKASI ─────────────────────────────────────────────────
  static const Color _bgColor = Color(0xFF0F1923);
  static const Color _cardColor = Color(0xFF1A2535);
  static const Color _accentBlue = Color(0xFF2196F3);
  static const Color _textPrimary = Colors.white;
  static const Color _textSecondary = Color(0xFFB0BEC5);

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final brandsData = await _service.getBrands();
    final tokoData = await _service.getTokoFiltered(_activeFilter, brandId: _selectedBrandId);
    
    if (mounted) {
      setState(() {
        _brands = brandsData;
        _tokoList = tokoData;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadTokoOnly() async {
    final data = await _service.getTokoFiltered(_activeFilter, brandId: _selectedBrandId);
    if (mounted) setState(() => _tokoList = data);
  }

  void _onSearchChanged() async {
    final query = _searchController.text;
    final data = await _service.searchToko(query);
    if (mounted) setState(() => _tokoList = data);
  }

  void _onFilterTap(String filter) {
    setState(() => _activeFilter = filter);
    _loadTokoOnly();
  }

  void _onBrandTap(String brandId) {
    setState(() {
      if (_selectedBrandId == brandId) {
        _selectedBrandId = null; 
      } else {
        _selectedBrandId = brandId;
      }
    });
    _loadTokoOnly();
  }

  // ─── BUILD UTAMA ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      
      // ─── APPBAR DENGAN TOMBOL BACK LINGKARAN ───
      appBar: AppBar(
        backgroundColor: _bgColor,
        elevation: 0,
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20.0),
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white54, width: 1.2),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new, 
                color: Colors.white, 
                size: 16,
              ),
            ),
          ),
        ),
        title: const Text(
          'Halaman Toko',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),

      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          color: _accentBlue,
          backgroundColor: _cardColor,
          child: CustomScrollView(
            slivers: [
              // Judul: Cari Brand Laptop
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 20, 20, 16),
                  child: Text(
                    'Cari brand laptop anda',
                    style: TextStyle(
                      color: _textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              
              // Grid Brand Laptop
              _isLoading && _brands.isEmpty
                  ? const SliverToBoxAdapter(
                      child: Center(child: CircularProgressIndicator(color: _accentBlue)))
                  : SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: SliverGrid(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          childAspectRatio: 0.85,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            if (index == 8) return _buildBrandLainnya();
                            if (index < _brands.length) {
                              return _buildBrandCard(_brands[index]);
                            }
                            return const SizedBox.shrink();
                          },
                          childCount: _brands.length > 8 ? 9 : _brands.length + 1,
                        ),
                      ),
                    ),

              // Search Bar
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: TextField(
                      controller: _searchController,
                      style: const TextStyle(color: _textPrimary),
                      decoration: const InputDecoration(
                        hintText: 'Cari toko disini atau toko disini',
                        hintStyle: TextStyle(color: _textSecondary, fontSize: 13),
                        prefixIcon: Icon(Icons.search, color: _textSecondary),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ),
              ),

              // Filter Chips (Terdekat, Populer, dll)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Row(
                    children: [
                      const Icon(Icons.sort, color: _textPrimary, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: TokoLengkapService.filterOptions.map((filter) {
                              final isActive = _activeFilter == filter;
                              return GestureDetector(
                                onTap: () => _onFilterTap(filter),
                                child: Container(
                                  margin: const EdgeInsets.only(right: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isActive ? _accentBlue : Colors.transparent,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isActive ? _accentBlue : _textSecondary.withOpacity(0.5),
                                    ),
                                  ),
                                  child: Text(
                                    filter,
                                    style: TextStyle(
                                      color: isActive ? Colors.white : _textSecondary,
                                      fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Judul: Daftar Toko
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Text(
                    'Daftar Toko',
                    style: TextStyle(
                      color: _textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),

              // List Daftar Toko (Card Besar)
              _isLoading
                  ? const SliverToBoxAdapter(
                      child: Center(child: CircularProgressIndicator(color: _accentBlue)))
                  : _tokoList.isEmpty
                      ? const SliverToBoxAdapter(
                          child: Center(
                            child: Padding(
                              padding: EdgeInsets.all(32.0),
                              child: Text('Toko tidak ditemukan', style: TextStyle(color: _textSecondary)),
                            ),
                          ),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                child: _buildTokoCard(_tokoList[index]),
                              );
                            },
                            childCount: _tokoList.length,
                          ),
                        ),
              
              const SliverToBoxAdapter(child: SizedBox(height: 40)), 
            ],
          ),
        ),
      ),
    );
  }

  // ─── SUB-WIDGET COMPONENTS ────────────────────────────────────────────────

  Widget _buildBrandCard(Map<String, dynamic> brand) {
    final isSelected = _selectedBrandId == brand['id'];
    
    return GestureDetector(
      onTap: () => _onBrandTap(brand['id']),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? _accentBlue : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Center(
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      brand['nama'],
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            brand['nama'],
            style: const TextStyle(color: _textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildBrandLainnya() {
    return Column(
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _accentBlue.withOpacity(0.5)),
            ),
            child: const Center(
              child: Text(
                'Lainnya...',
                style: TextStyle(color: _textPrimary, fontSize: 12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text('', style: TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildTokoCard(Map<String, dynamic> toko) {
    final hasImage = toko['foto_url'] != null && toko['foto_url'].toString().isNotEmpty;

    return Container(
      height: 180,
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        image: DecorationImage(
          image: NetworkImage(hasImage 
              ? toko['foto_url'] 
              : 'https://via.placeholder.com/400x200/1A2535/ffffff?text=No+Image'),
          fit: BoxFit.cover,
          colorFilter: const ColorFilter.mode(Colors.black54, BlendMode.darken),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ikon Jenis Perangkat/Brand
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.laptop_mac, size: 20, color: Colors.black),
            ),
            const Spacer(),
            Text(
              toko['nama'],
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 14),
                const SizedBox(width: 4),
                Text(
                  '${toko['rating']} (${toko['review_count']} Review)',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('|', style: TextStyle(color: Colors.white70)),
                ),
                const Icon(Icons.location_on, color: Colors.white, size: 14),
                const SizedBox(width: 4),
                Text(
                  '${toko['toko_tersedia']} Toko Tersedia',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accentBlue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Pelajari lebih lanjut', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}