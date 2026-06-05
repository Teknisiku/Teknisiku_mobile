import 'package:flutter/material.dart';
import 'package:teknisiku/service/teknisi_service.dart';
import 'package:teknisiku/service/auth_service.dart';

class OwnerTeknisiPage extends StatefulWidget {
  const OwnerTeknisiPage({super.key});

  @override
  State<OwnerTeknisiPage> createState() => _OwnerTeknisiPageState();
}

class _OwnerTeknisiPageState extends State<OwnerTeknisiPage> {
  final TeknisiService _teknisiService = TeknisiService();
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _allBranches = [];
  List<dynamic> _allTeknisi = [];
  List<dynamic> _filteredTeknisi = [];
  
  String? _selectedBranchId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final userId = AuthService.currentUserProfile?['id_user'] ?? AuthService.currentUserProfile?['id'];
    
    if (userId != null) {
      final branches = await _teknisiService.getCabangByOwner(userId);
      final teknisi = await _teknisiService.getAllTeknisi();
      
      setState(() {
        _allBranches = branches;
        _allTeknisi = teknisi;
        _isLoading = false;
        if (_allBranches.isNotEmpty) {
          _selectedBranchId = "all"; // Default to show all from owned branches
        }
        _filterTeknisi();
      });
    }
  }

  void _filterTeknisi() {
    final query = _searchController.text.toLowerCase();
    
    // Get list of branch IDs owned by this owner
    final ownedBranchIds = _allBranches.map((b) => b['id_cabang'].toString()).toList();

    setState(() {
      _filteredTeknisi = _allTeknisi.where((t) {
        final String branchId = t['id_cabang'].toString();
        final String name = (t['pengguna']?['nama'] ?? "").toString().toLowerCase();
        final String branchName = (t['cabang']?['nama_cabang'] ?? "").toString().toLowerCase();
        
        // Check if technician belongs to one of owner's branches
        bool belongsToOwner = ownedBranchIds.contains(branchId);
        if (!belongsToOwner) return false;

        // Filter by selected branch dropdown
        bool matchesBranch = _selectedBranchId == "all" || branchId == _selectedBranchId;
        
        // Filter by search query (name or branch name)
        bool matchesQuery = name.contains(query) || branchName.contains(query);
        
        return matchesBranch && matchesQuery;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);
    const Color secondaryBg = Color(0xFF0A192F);
    const Color accentBlue = Color(0xFF1E6AFB);
    const Color accentOrange = Color(0xFFFF8C00);

    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Manajemen Teknisi", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: accentOrange))
        : Column(
            children: [
              // 1. FILTER SECTION
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Column(
                  children: [
                    // Search Bar
                    Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: secondaryBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) => _filterTeknisi(),
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: const InputDecoration(
                          hintText: "Cari nama teknisi atau cabang...",
                          hintStyle: TextStyle(color: Colors.white24),
                          prefixIcon: Icon(Icons.search, color: Colors.white24),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    // Branch Dropdown
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: secondaryBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedBranchId,
                          dropdownColor: secondaryBg,
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: accentOrange),
                          items: [
                            const DropdownMenuItem(
                              value: "all",
                              child: Text("Semua Cabang Anda", style: TextStyle(color: Colors.white, fontSize: 14)),
                            ),
                            ..._allBranches.map((branch) {
                              return DropdownMenuItem(
                                value: branch['id_cabang'].toString(),
                                child: Text(branch['nama_cabang'], style: const TextStyle(color: Colors.white, fontSize: 14)),
                              );
                            }).toList(),
                          ],
                          onChanged: (val) {
                            setState(() {
                              _selectedBranchId = val;
                              _filterTeknisi();
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 2. TECHNICIAN LIST
              Expanded(
                child: _filteredTeknisi.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.engineering_outlined, color: Colors.white10, size: 64),
                          const SizedBox(height: 16),
                          Text("Tidak ada teknisi ditemukan", style: TextStyle(color: Colors.white24)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      physics: const BouncingScrollPhysics(),
                      itemCount: _filteredTeknisi.length,
                      itemBuilder: (context, index) {
                        final teknisi = _filteredTeknisi[index];
                        return _buildTeknisiCard(teknisi);
                      },
                    ),
              ),
            ],
          ),
    );
  }

  Widget _buildTeknisiCard(dynamic teknisi) {
    final pengguna = teknisi['pengguna'] ?? {};
    final cabang = teknisi['cabang'] ?? {};
    const Color secondaryBg = Color(0xFF0A192F);
    const Color accentOrange = Color(0xFFFF8C00);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: secondaryBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            // TODO: Detail Teknisi untuk Approval/Management
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Avatar
                CircleAvatar(
                  radius: 28,
                  backgroundColor: accentOrange.withOpacity(0.1),
                  backgroundImage: pengguna['gambar_profile'] != null ? NetworkImage(pengguna['gambar_profile']) : null,
                  child: pengguna['gambar_profile'] == null 
                    ? const Icon(Icons.person, color: accentOrange) 
                    : null,
                ),
                const SizedBox(width: 16),
                
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pengguna['nama'] ?? "-",
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.store_rounded, color: Colors.white38, size: 14),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              cabang['nama_cabang'] ?? "Tanpa Cabang",
                              style: const TextStyle(color: Colors.white38, fontSize: 12),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          "Aktif",
                          style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const Icon(Icons.chevron_right_rounded, color: Colors.white24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
