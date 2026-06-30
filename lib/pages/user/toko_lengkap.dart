import 'package:flutter/material.dart';
import '../../service/toko_lengkap_service.dart';
import 'detail_toko_page.dart';

class TokoLengkapPage extends StatefulWidget {
  const TokoLengkapPage({super.key});

  @override
  State<TokoLengkapPage> createState() => _TokoLengkapPageState();
}

class _TokoLengkapPageState extends State<TokoLengkapPage> {
  final TokoLengkapService _service = TokoLengkapService();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _allToko = [];
  List<Map<String, dynamic>> _displayedToko = [];
  bool _isLoading = true;
  
  String _activeFilter = 'Populer'; 
  String _searchQuery = '';

  static const Color _bgColor = Color(0xFF020C1B);
  static const Color _cardColor = Color(0xFF0A192F);
  static const Color _accentBlue = Color(0xFF1E6AFB);
  static const Color _textSecondary = Color(0xFF94A3B8);
  static const Color _borderColor = Color(0xFF1E3A5F);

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
    final results = await _service.getTokoList();
    if (!mounted) return;
    setState(() {
      _allToko = List<Map<String, dynamic>>.from(results)
          .where((toko) => (toko['total_cabang'] as int? ?? 0) > 0)
          .toList();
      _applyFilters();
      _isLoading = false;
    });
  }

  void _onSearchChanged() {
    _searchQuery = _searchController.text;
    _applyFilters();
  }

  void _onFilterTap(String filter) {
    setState(() {
      _activeFilter = filter;
    });
    _applyFilters();
  }

  void _applyFilters() {
    setState(() {
      var list = _service.searchTokoLocally(_allToko, _searchQuery);
      list = _service.filterByPlatform(list, null);
      _displayedToko = _service.sortToko(list, _activeFilter);
    });
  }

  @override
  Widget build(BuildContext context) {
    final filterOptions = TokoLengkapService.filterOptions;

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _bgColor,
        elevation: 0,
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white38, width: 1.2),
              ),
              child: const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 16),
            ),
          ),
        ),
        title: const Text('Toko',
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18)),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: _accentBlue,
        backgroundColor: _cardColor,
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            
            // 1. SEARCH BAR
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Container(
                  height: 45,
                  decoration: BoxDecoration(
                    color: _cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Cari cabang brand atau lokasi service...',
                      hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                      prefixIcon: const Icon(Icons.search, color: Colors.grey, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, color: Colors.grey, size: 18),
                              onPressed: () {
                                _searchController.clear();
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ),
            ),
            
            // 2. FILTER SECTION
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: SizedBox(
                  height: 38,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: filterOptions.length,
                    itemBuilder: (context, index) {
                      final filter = filterOptions[index];
                      bool isSelected = _activeFilter == filter;
                      
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: InkWell(
                          onTap: () => _onFilterTap(filter),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected ? _accentBlue : _cardColor,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSelected ? Colors.transparent : Colors.white12,
                              ),
                            ),
                            child: Text(
                              filter,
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
                ),
              ),
            ),
            
            // 3. LIST TOKO
            _buildStoreSection(),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

  Widget _buildStoreSection() {
    if (_isLoading) {
      return const SliverToBoxAdapter(
        child: Center(child: CircularProgressIndicator(color: _accentBlue)),
      );
    }
    if (_displayedToko.isEmpty) {
      return const SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(40),
            child: Column(
              children: [
                Icon(Icons.store_mall_directory_outlined, color: _textSecondary, size: 48),
                SizedBox(height: 12),
                Text('Toko tidak ditemukan', style: TextStyle(color: _textSecondary, fontSize: 14)),
              ],
            ),
          ),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 0.65,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            return _buildTokoCard(_displayedToko[index]);
          },
          childCount: _displayedToko.length,
        ),
      ),
    );
  }

  Widget _buildTokoCard(Map<String, dynamic> toko) {
    final idToko = (toko['id_toko'] ?? '').toString();
    final namaToko = (toko['nama_toko'] ?? 'Toko').toString();
    final logoUrl = (toko['logo_toko'] ?? '').toString();
    final deskripsi = (toko['deskripsi'] ?? '').toString();
    final ratingVal = toko['rating'];
    final ratingStr = ratingVal != null && ratingVal.toString() != '0' && ratingVal.toString() != '0.0' ? ratingVal.toString() : '-';
    final reviewCount = toko['review_count'] as int? ?? 0;
    final totalCabang = toko['total_cabang'] as int? ?? 0;
    final isOpen = toko['is_open'] == true;
    final totalLayanan = toko['total_layanan'] as int? ?? 0;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetailTokoPage(
              idToko: idToko,
              namaToko: namaToko,
              logoUrl: logoUrl,
              deskripsi: deskripsi,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isOpen ? Colors.white10 : Colors.red.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: double.infinity,
                        height: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white10,
                          image: logoUrl.isNotEmpty ? DecorationImage(image: NetworkImage(logoUrl), fit: BoxFit.cover) : null,
                        ),
                        child: logoUrl.isEmpty ? const Icon(Icons.store, color: Colors.grey, size: 40) : null,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isOpen ? Colors.green.withOpacity(0.9) : Colors.red.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isOpen ? Icons.check_circle_rounded : Icons.block_rounded,
                              size: 10,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              isOpen ? "Buka" : "Tutup",
                              style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: _accentBlue.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.storefront, color: Colors.white, size: 10),
                            const SizedBox(width: 3),
                            Text(
                              "$totalCabang Cabang",
                              style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 10, right: 10, bottom: 12, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(namaToko, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.category, color: Colors.grey, size: 12),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text("Jasa & Produk: $totalLayanan", maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.grey, fontSize: 10)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  SizedBox(
                    height: 36,
                    child: Text(
                      deskripsi.isNotEmpty ? deskripsi : '',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white60, fontSize: 9),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Color(0xFFFF8C00), size: 15),
                      Text(" $ratingStr", style: const TextStyle(color: Colors.white70, fontSize: 11)),
                      Text(reviewCount > 0 ? " ($reviewCount ulasan)" : "", style: const TextStyle(color: Colors.white54, fontSize: 10)),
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

}