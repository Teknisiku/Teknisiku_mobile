import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:teknisiku/models/katalog_produk_model.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/katalog_produk_service.dart';
import 'package:teknisiku/service/katalog_produk_detail_service.dart';
import 'package:teknisiku/service/cabangdetail_service.dart';

class TeknisiProdukPage extends StatefulWidget {
  const TeknisiProdukPage({super.key});

  @override
  State<TeknisiProdukPage> createState() => _TeknisiProdukPageState();
}

class _TeknisiProdukPageState extends State<TeknisiProdukPage> {
  final KatalogProdukService _service = KatalogProdukService();
  final String _baseUrl = dotenv.env['GATEWAY_URL'] ?? "";
  final _supabase = Supabase.instance.client;

  String? _idCabang;
  List<KatalogProdukModel> _produkList = [];
  List<KatalogProdukModel> _filteredProdukList = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadCabangAndProduk();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  String get _baseUrlClean {
    if (_baseUrl.endsWith('/')) return _baseUrl.substring(0, _baseUrl.length - 1);
    return _baseUrl;
  }

  Future<void> _loadCabangAndProduk() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final token = await _getToken();
      if (token == null) {
        setState(() => _isLoading = false);
        return;
      }
      final cleanToken = token.replaceAll('"', '').trim();

      // 1. Ambil id_user
      final profile = AuthService.currentUserProfile;
      final idUser = profile?['id_user']?.toString() ?? 
                     profile?['id']?.toString();

      if (idUser == null) {
        setState(() => _isLoading = false);
        return;
      }
      final cleanIdUser = idUser.replaceAll('"', '').trim();

      // 2. Ambil id_cabang
      var rawIdCabang = profile?['id_cabang']?.toString() ?? 
                        profile?['cabang_id']?.toString();

      // Fallback 1: Gateway
      if (rawIdCabang == null || rawIdCabang.isEmpty) {
        final responseTeknisi = await http.get(
          Uri.parse('$_baseUrlClean/teknisi'),
          headers: {'Authorization': 'Bearer $cleanToken', 'Accept': 'application/json'}
        );

        if (responseTeknisi.statusCode == 200) {
          final decoded = json.decode(responseTeknisi.body);
          List<dynamic> allTeknisi = (decoded is Map) ? (decoded['data'] ?? []) : (decoded ?? []);
          final myData = allTeknisi.firstWhere(
            (t) => (t['id_user'] ?? t['user_id'] ?? '').toString().replaceAll('"', '').trim().toLowerCase() == cleanIdUser.toLowerCase(),
            orElse: () => null
          );
          if (myData != null) {
            rawIdCabang = (myData['id_cabang'] ?? myData['cabang_id'])?.toString();
          }
        }
      }

      // Fallback 2: Supabase
      if (rawIdCabang == null || rawIdCabang.isEmpty) {
        final res = await _supabase.from('teknisi').select('id_cabang').eq('id_user', cleanIdUser).maybeSingle();
        if (res != null) {
          rawIdCabang = res['id_cabang']?.toString();
        }
      }

      if (rawIdCabang == null || rawIdCabang.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }

      final String targetIdCabang = rawIdCabang.replaceAll('"', '').trim();
      
      // Update cache di AuthService
      if (AuthService.currentUserProfile != null) {
        AuthService.currentUserProfile!['id_cabang'] = targetIdCabang;
      }

      _idCabang = targetIdCabang;

      // 3. Load produk by cabang
      final data = await _service.getProdukByCabang(targetIdCabang);
      
      if (!mounted) return;

      setState(() {
        _produkList = data.where((p) {
          final String pIdCabang = p.idCabang.toString().replaceAll('"', '').trim();
          return pIdCabang == targetIdCabang.replaceAll('"', '').trim();
        }).toList();
        _filteredProdukList = List.from(_produkList);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _filterProduk(String query) {
    setState(() {
      _filteredProdukList = query.isEmpty
          ? _produkList
          : _produkList
              .where((p) =>
                  p.namaProduk.toLowerCase().contains(query.toLowerCase()) ||
                  p.deskripsi.toLowerCase().contains(query.toLowerCase()))
              .toList();
    });
  }

  String _formatHarga(double harga) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(harga);
  }

  void _goToDetailPage(KatalogProdukModel produk) {
    if (_idCabang == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TeknisiProdukDetailPage(
          produk: produk,
          idCabang: _idCabang!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFFE8A020),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search bar
          TextField(
            controller: _searchController,
            onChanged: _filterProduk,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Cari katalog produk...',
              hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
              prefixIcon: const Icon(Icons.search, color: Color(0xFFE8A020), size: 20),
              filled: true,
              fillColor: const Color(0xFF151D30),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Konten list produk
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadCabangAndProduk,
              color: const Color(0xFFE8A020),
              child: _filteredProdukList.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.2,
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.inventory_2_outlined,
                              color: Colors.white24,
                              size: 48,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Produk tidak ditemukan\natau cabang belum memiliki produk.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white38),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF151D30),
                              ),
                              onPressed: _loadCabangAndProduk,
                              icon: const Icon(Icons.refresh,
                                  color: Color(0xFFE8A020), size: 16),
                              label: const Text('Muat Ulang',
                                  style: TextStyle(color: Colors.white)),
                            ),
                          ],
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _filteredProdukList.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final p = _filteredProdukList[i];
                        return _ProdukCardTeknisi(
                          produk: p,
                          currentCabangId: _idCabang!,
                          hargaFormatted: _formatHarga(p.estimasiHarga),
                          onTap: () => _goToDetailPage(p),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Card Produk Teknisi ──────────────────────────────────────────────
class _ProdukCardTeknisi extends StatelessWidget {
  final KatalogProdukModel produk;
  final String currentCabangId; 
  final String hargaFormatted;
  final VoidCallback onTap;

  const _ProdukCardTeknisi({
    required this.produk,
    required this.currentCabangId,
    required this.hargaFormatted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isAktif = produk.statusProduk.toLowerCase() == 'aktif';

    final String cleanProdCabangId = produk.idCabang.toString().replaceAll('"', '').trim();
    final String cleanCurrentCabangId = currentCabangId.replaceAll('"', '').trim();

    final int displayStok = (cleanProdCabangId == cleanCurrentCabangId) 
        ? produk.stok 
        : 0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF151D30),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.04)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: produk.gambar.isNotEmpty
                  ? Image.network(
                      produk.gambar,
                      width: 85,
                      height: 85,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _imgPlaceholder(),
                    )
                  : _imgPlaceholder(),
            ),
            const SizedBox(width: 12),
            
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    produk.namaProduk,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isAktif
                          ? Colors.green.withOpacity(0.15)
                          : Colors.grey.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: isAktif ? Colors.green : Colors.grey,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      isAktif ? 'Aktif' : 'Nonaktif',
                      style: TextStyle(
                        color: isAktif ? Colors.greenAccent : Colors.white54,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),

                  Text(
                    produk.deskripsi,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 12),
                  ),
                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        hargaFormatted,
                        style: const TextStyle(
                          color: Color(0xFFE8A020),
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: displayStok > 0
                              ? const Color(0xFF0A3D62)
                              : Colors.red.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: displayStok > 0
                                ? const Color(0xFF1A8FE3)
                                : Colors.redAccent,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 13,
                              color: displayStok > 0
                                  ? const Color(0xFF1A8FE3)
                                  : Colors.redAccent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Stok: $displayStok',
                              style: TextStyle(
                                color: displayStok > 0
                                    ? const Color(0xFF1A8FE3)
                                    : Colors.redAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  
                  Text(
                    'Garansi: ${produk.garansi}',
                    style: const TextStyle(
                        color: Colors.white38, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
        width: 85,
        height: 85,
        decoration: BoxDecoration(
          color: const Color(0xFF0A0E1A),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.image_not_supported,
            color: Colors.white24, size: 28),
      );
}

// ── Detail Produk Teknisi ────────────────────────────────────────────
class TeknisiProdukDetailPage extends StatefulWidget {
  final KatalogProdukModel produk;
  final String idCabang;

  const TeknisiProdukDetailPage({
    super.key,
    required this.produk,
    required this.idCabang,
  });

  @override
  State<TeknisiProdukDetailPage> createState() => _TeknisiProdukDetailPageState();
}

class _TeknisiProdukDetailPageState extends State<TeknisiProdukDetailPage> {
  final KatalogProdukDetailService _detailService = KatalogProdukDetailService();
  final CabangDetailService _cabangDetailService = CabangDetailService();

  late KatalogProdukModel _produkLokal;
  List<String> _gambarList = [];
  int _totalTerjual = 0;
  List<Map<String, dynamic>> _reviews = [];
  bool _loadingData = true;
  late bool _isAktif;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _produkLokal = widget.produk;
    _isAktif = _produkLokal.statusProduk.toLowerCase() == 'aktif';
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    if (!mounted) return;
    setState(() => _loadingData = true);

    final Set<String> semuaGambarSet = {};

    // 1. Gambar utama
    if (_produkLokal.gambar.isNotEmpty) {
      semuaGambarSet.add(_produkLokal.gambar);
    }

    // 2. Sub gambar dari model
    semuaGambarSet.addAll(_produkLokal.subGambar);

    // 3. Fallback
    if (semuaGambarSet.length <= 1) {
      final gambarDariSupabase = await _detailService.getGambarProduk(_produkLokal.idKatalogProduk);
      semuaGambarSet.addAll(gambarDariSupabase);
    }

    // Load total sold & transaksi
    final results = await Future.wait([
      _detailService.getTotalTerjual(_produkLokal.idKatalogProduk),
      _detailService.getTransaksiProduk(_produkLokal.idKatalogProduk),
    ]);

    final int totalTerjualLocal = results[0] as int;
    final List<Map<String, dynamic>> rawTransaksi = results[1] as List<Map<String, dynamic>>;

    List<Map<String, dynamic>> compiledReviews = [];
    Set<String> processedTrxIds = {};

    void addReviewFromTransaksi(List<Map<String, dynamic>> listData) {
      for (var dt in listData) {
        if (dt['transaksi'] is Map) {
          final t = Map<String, dynamic>.from(dt['transaksi'] as Map);
          if (t['skor_review'] != null) {
            final String trxId = t['id_transaksi']?.toString() ?? t['id']?.toString() ?? t.hashCode.toString();
            if (!processedTrxIds.contains(trxId)) {
              compiledReviews.add(t);
              processedTrxIds.add(trxId);
            }
          }
        }
      }
    }

    addReviewFromTransaksi(rawTransaksi);

    // Ulasan dari cabang dengan nama produk sama
    final String namaProdukSearch = _produkLokal.namaProduk.trim().toLowerCase();

    try {
      final detailCabang = await _cabangDetailService.getDetailCabang(widget.idCabang);
      if (detailCabang != null && detailCabang['reviews'] is List) {
        for (var r in (detailCabang['reviews'] as List)) {
          if (r is Map) {
            final produkField = r['produk'];
            bool match = false;
            if (produkField is List) {
              match = produkField.any((p) => p.toString().trim().toLowerCase() == namaProdukSearch);
            } else if (produkField is String) {
              match = produkField.trim().toLowerCase() == namaProdukSearch;
            }

            if (match) {
              final String trxId = r['id_transaksi']?.toString() ?? r['id']?.toString() ?? r['transaksi_id']?.toString() ?? r.hashCode.toString();
              if (!processedTrxIds.contains(trxId)) {
                compiledReviews.add({
                  'id_transaksi': r['id_transaksi'] ?? r['id'] ?? r['transaksi_id'],
                  'skor_review': r['skor_review'],
                  'komentar_review': r['comment'],
                  'gambar_review': r['gambar_review'],
                  'pengguna': {
                    'nama': r['user'],
                    'gambar_profile': r['gambar_profile'],
                  }
                });
                processedTrxIds.add(trxId);
              }
            }
          }
        }
      }
    } catch (_) {}

    if (!mounted) return;

    setState(() {
      _gambarList = semuaGambarSet.toList();
      _totalTerjual = totalTerjualLocal;
      _reviews = compiledReviews;
      _loadingData = false;
      _currentPage = 0;
    });
  }

  String _formatHarga(double harga) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(harga);
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);

    return Scaffold(
      backgroundColor: primaryBg,
      body: _loadingData
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00)))
          : Stack(
              children: [
                _buildContent(),
                _buildTopBar(context),
              ],
            ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    const Color primaryBg = Color(0xFF020C1B);

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 10,
          bottom: 20,
          left: 16,
          right: 16,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              primaryBg.withOpacity(0.95),
              primaryBg.withOpacity(0.7),
              Colors.transparent,
            ],
            stops: const [0.0, 0.6, 1.0],
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.black45,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 16),
            const Text(
              'Detail Produk',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    const Color cardBg = Color(0xFF151D30);
    const Color accentOrange = Color(0xFFFF8C00);
    const Color accentBlue = Color(0xFF1E6AFB);

    final String title = _produkLokal.namaProduk;
    final String price = _formatHarga(_produkLokal.estimasiHarga);
    final String deskripsi = _produkLokal.deskripsi.isNotEmpty
        ? _produkLokal.deskripsi
        : 'Tidak ada deskripsi produk.';
    final String garansi = _produkLokal.garansi.isNotEmpty ? _produkLokal.garansi : '-';

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildImageCarousel(),

          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildBadge(
                      _isAktif ? 'Aktif' : 'Nonaktif',
                      _isAktif ? Colors.green : Colors.grey,
                      isSolid: true,
                    ),
                    const Spacer(),
                    _buildBadge('${_produkLokal.stok} Stok', accentBlue, isSolid: true),
                  ],
                ),
                const SizedBox(height: 20),

                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

                Text(
                  price,
                  style: const TextStyle(
                    color: accentOrange,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),

                // Read-only status card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.04)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _isAktif ? Icons.check_circle_outline : Icons.highlight_off,
                        color: _isAktif ? Colors.greenAccent : Colors.white38,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isAktif ? 'Tersedia' : 'Tidak Tersedia',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _isAktif
                                  ? 'Produk aktif dan dapat dibeli/digunakan.'
                                  : 'Produk nonaktif dan tidak tersedia.',
                              style: const TextStyle(
                                color: Colors.white38,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                const Text(
                  'Deskripsi Produk',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  deskripsi,
                  style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 24),

                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: _buildInfoCard(
                        title: 'Total Terjual',
                        content: '$_totalTerjual',
                        color: cardBg,
                        icon: Icons.local_mall_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: _buildInfoCard(
                        title: 'Garansi Toko',
                        content: garansi,
                        color: accentOrange,
                        icon: Icons.verified_user,
                      ),
                    ),
                  ],
                ),

                if (_reviews.isNotEmpty) ...[
                  const SizedBox(height: 32),
                  _buildReviewHeader(),
                  const SizedBox(height: 16),
                  ..._reviews.map((r) => _buildReviewCard(r, accentOrange)),
                ],

                const SizedBox(height: 100),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageCarousel() {
    return SizedBox(
      height: 350,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: _gambarList.length > 1 ? _gambarList.length : 1,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (context, index) {
              final url = _gambarList.isNotEmpty ? _gambarList[index] : '';
              return Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF0A192F),
                  image: url.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(url),
                          fit: BoxFit.cover,
                          onError: (_, __) {},
                        )
                      : null,
                ),
                child: url.isEmpty
                    ? const Center(
                        child: Icon(Icons.image_not_supported, color: Colors.white24, size: 80),
                      )
                    : null,
              );
            },
          ),
          if (_gambarList.length > 1)
            Positioned(
              left: 20,
              bottom: 20,
              child: Row(
                children: List.generate(_gambarList.length, (i) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 6),
                    width: _currentPage == i ? 20 : 8,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _currentPage == i ? const Color(0xFFFF8C00) : Colors.white38,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBadge(String text, Color color, {bool isSolid = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isSolid ? color : Colors.transparent,
        border: isSolid ? null : Border.all(color: Colors.white24),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required String content,
    required Color color,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.04)),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: const TextStyle(color: Colors.white70, fontSize: 9)),
                Text(
                  content,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewHeader() {
    final total = _reviews.length;
    double avg = 0;
    int sum = 0;
    for (var r in _reviews) {
      sum += int.tryParse(r['skor_review'].toString()) ?? 0;
    }
    avg = total > 0 ? sum / total : 0;

    return Row(
      children: [
        const Text(
          'Ulasan Produk',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const Spacer(),
        const Icon(Icons.star_rounded, color: Color(0xFFFF8C00), size: 18),
        const SizedBox(width: 4),
        Text(
          avg.toStringAsFixed(1),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(width: 4),
        Text(
          '($total)',
          style: const TextStyle(color: Colors.white38, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildReviewCard(Map<String, dynamic> review, Color accentOrange) {
    final skor = int.tryParse(review['skor_review'].toString()) ?? 0;
    final komentar = review['komentar_review']?.toString() ?? '';
    final gambar = review['gambar_review']?.toString() ?? '';
    final namaUser = review['pengguna']?['nama']?.toString() ?? 'Pengguna';
    final fotoUser = review['pengguna']?['gambar_profile']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF151D30),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.04)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundImage: fotoUser.isNotEmpty ? NetworkImage(fotoUser) : null,
                child: fotoUser.isEmpty
                    ? const Icon(Icons.person, color: Colors.white38, size: 18)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  namaUser,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (i) {
                  return Icon(
                    i < skor ? Icons.star : Icons.star_border,
                    color: accentOrange,
                    size: 14,
                  );
                }),
              ),
            ],
          ),
          if (komentar.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              komentar,
              style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.5),
            ),
          ],
          if (gambar.isNotEmpty) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  gambar,
                  height: 100,
                  width: 100,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
