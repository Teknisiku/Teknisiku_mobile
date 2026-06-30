import 'package:flutter/material.dart';
import 'package:teknisiku/service/dashboard_service.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/pages/user/perangkat_saya.dart';
import 'package:teknisiku/pages/user/ubah_profil.dart';
import 'package:teknisiku/pages/user/favorit_page.dart';
import 'package:teknisiku/pages/user/ajuan_partnership_page.dart';
import 'package:teknisiku/pages/user/konfigurasi_pengguna.dart';
import 'package:teknisiku/pages/nonuser/owner_pengaturan_pembayaran.dart';
import 'package:teknisiku/pages/nonuser/owner_pengaturan_antrian.dart';
import 'package:teknisiku/pages/nonuser/owner_jam_operasional_page.dart';

import 'package:teknisiku/pages/user/ajuan_cabang_owner.dart';
import 'package:teknisiku/pages/user/edit_toko_page.dart';
import 'package:teknisiku/service/ajuan_service.dart';
import 'package:teknisiku/service/cabangdetail_service.dart';

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  final DashboardService _dashboardService = DashboardService();
  final AuthService _authService = AuthService();
  final AjuanService _ajuanService = AjuanService();
  final CabangDetailService _cabangDetailService = CabangDetailService();

  late Future<Map<String, dynamic>?> _profileFuture;
  late Future<List<dynamic>> _devicesFuture;
  late Future<bool> _hasPendingAjuanFuture;
  bool _isLoggingOut = false;
  Map<String, dynamic>? _ownerToko;
  Map<String, dynamic>? _mainBranchDetail;
  bool _hasPendingCabangStatus = false;
  bool _hasSemuaCabangTeknisi = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = _dashboardService.getUserProfile();
    _devicesFuture = _authService.getUserDevices();
    _hasPendingAjuanFuture = _checkPendingAjuan();
    _fetchOwnerToko();
    _fetchMainBranchDetail();
    _fetchPendingCabangStatus();
    _fetchSemuaCabangTeknisiStatus();
  }

  Future<void> _fetchPendingCabangStatus() async {
    final hasPending = await _checkPendingCabang();
    if (mounted) {
      setState(() {
        _hasPendingCabangStatus = hasPending;
      });
    }
  }

  Future<void> _fetchSemuaCabangTeknisiStatus() async {
    final hasSemua = await _checkSemuaCabangPunyaTeknisi();
    if (mounted) {
      setState(() {
        _hasSemuaCabangTeknisi = hasSemua;
      });
    }
  }

  Future<bool> _checkSemuaCabangPunyaTeknisi() async {
    final userId = AuthService.currentUserProfile?['id_user'] ?? AuthService.currentUserProfile?['id'];
    if (userId == null) return false;

    try {
      final List<dynamic> branches = await _authService.supabase
          .from('cabang')
          .select('id_cabang')
          .eq('id_owner', userId)
          .neq('status_approval', 'banned');
          
      if (branches.isEmpty) return false;
      
      for (var branch in branches) {
        final teknisi = await _authService.supabase
            .from('teknisi')
            .select('id_teknisi')
            .eq('id_cabang', branch['id_cabang'])
            .eq('status_aktif', true)
            .limit(1)
            .maybeSingle();
            
        if (teknisi == null) {
          return false;
        }
      }
      return true;
    } catch (e) {
      debugPrint("DEBUG ERROR _checkSemuaCabangPunyaTeknisi: $e");
      return false;
    }
  }

  Future<void> _fetchMainBranchDetail() async {
    final userId = AuthService.currentUserProfile?['id_user'] ?? AuthService.currentUserProfile?['id'];
    if (userId == null) return;

    try {
      final response = await _authService.supabase
          .from('cabang')
          .select('id_cabang')
          .eq('id_owner', userId)
          .neq('status_approval', 'banned')
          .order('created_at', ascending: true)
          .limit(1)
          .maybeSingle();
      
      if (response != null && response['id_cabang'] != null) {
        final detail = await _cabangDetailService.getDetailCabang(response['id_cabang'].toString());
        if (mounted) {
          setState(() {
            _mainBranchDetail = detail;
          });
        }
      }
    } catch (e) {
      debugPrint("DEBUG ERROR _fetchMainBranchDetail: $e");
    }
  }

  Future<void> _fetchOwnerToko() async {
    final userId = AuthService.currentUserProfile?['id_user'] ?? AuthService.currentUserProfile?['id'];
    if (userId != null) {
      final toko = await _ajuanService.getOwnerToko(userId);
      if (mounted) {
        setState(() {
          _ownerToko = toko;
        });
      }
    }
  }

  Future<bool> _checkPendingAjuan() async {
    final userId = AuthService.currentUserProfile?['id_user'] ?? AuthService.currentUserProfile?['id'];
    if (userId == null) return false;

    try {
      final response = await _authService.supabase
          .from('cabang')
          .select('id_cabang')
          .eq('id_owner', userId)
          .neq('status_approval', 'banned')
          .limit(1)
          .maybeSingle();
      
      return response != null;
    } catch (e) {
      debugPrint("DEBUG ERROR _checkPendingAjuan: $e");
      return false;
    }
  }

  Future<bool> _checkPendingCabang() async {
    final userId = AuthService.currentUserProfile?['id_user'] ?? AuthService.currentUserProfile?['id'];
    if (userId == null) return false;

    try {
      final response = await _authService.supabase
          .from('cabang')
          .select('id_cabang')
          .eq('id_owner', userId)
          .inFilter('status_approval', ['pending', 'pengajuan'])
          .limit(1)
          .maybeSingle();
      
      return response != null;
    } catch (e) {
      debugPrint("DEBUG ERROR _checkPendingCabang: $e");
      return false;
    }
  }

  Future<bool> _checkPendingTeknisi() async {
    final userId = AuthService.currentUserProfile?['id_user'] ?? AuthService.currentUserProfile?['id'];
    if (userId == null) return false;

    try {
      final response = await _authService.supabase
          .from('teknisi')
          .select('id_teknisi')
          .eq('id_user', userId)
          .limit(1)
          .maybeSingle();
      
      return response != null;
    } catch (e) {
      debugPrint("DEBUG ERROR _checkPendingTeknisi: $e");
      return false;
    }
  }

  Future<bool> _checkActiveTransaction() async {
    final userId = AuthService.currentUserProfile?['id_user'] ?? AuthService.currentUserProfile?['id'];
    if (userId == null) return false;

    try {
      // Cek Transaksi Aktif
      final trxResponse = await _authService.supabase
          .from('transaksi')
          .select('id_transaksi')
          .eq('id_user', userId)
          .not('status_servis', 'in', '("selesai","dibatalkan","ditolak")')
          .limit(1)
          .maybeSingle();
          
      // Cek Perangkat Aktif (selain normal, selesai, dibatalkan)
      final deviceResponse = await _authService.supabase
          .from('perangkat')
          .select('id_perangkat')
          .eq('id_user', userId)
          .not('status', 'in', '("normal","selesai","dibatalkan")')
          .limit(1)
          .maybeSingle();
      
      return trxResponse != null || deviceResponse != null;
    } catch (e) {
      debugPrint("DEBUG ERROR _checkActiveTransaction: $e");
      return false;
    }
  }

  void _showKriteriaDialog(bool hasTeknisi, bool hasCash, bool hasJam, bool hasProdukJasa, bool hasPending) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF0A192F),
          title: const Text("Kriteria Belum Terpenuhi", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Untuk dapat beroperasi atau menambah cabang, Anda harus memenuhi kriteria berikut:", style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 16),
              _buildChecklistItem("Setiap cabang memiliki minimal 1 teknisi aktif", hasTeknisi),
              _buildChecklistItem("Minimal 1 metode pembayaran aktif", hasCash),
              _buildChecklistItem("Minimal 1 jam operasional diatur", hasJam),
              _buildChecklistItem("Minimal 1 Produk ATAU 1 Jasa tersedia", hasProdukJasa),
              _buildChecklistItem("Tidak ada pengajuan cabang yang pending", !hasPending),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Tutup", style: TextStyle(color: Color(0xFFFF8C00))),
            )
          ],
        );
      },
    );
  }

  Widget _buildChecklistItem(String title, bool isMet) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isMet ? Icons.check_circle : Icons.cancel,
            color: isMet ? Colors.green : Colors.red,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: isMet ? Colors.white : Colors.grey,
                decoration: isMet ? TextDecoration.lineThrough : TextDecoration.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Profil Saya",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _profileFuture,
        builder: (context, profileSnapshot) {
          // 1. Tangani kondisi ketika data masih memuat
          if (profileSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF8C00)),
              ),
            );
          }

          if (profileSnapshot.hasError || !profileSnapshot.hasData) {
            return const Center(
              child: Text("Gagal memuat profil", style: TextStyle(color: Colors.white)),
            );
          }

          // 3. Ekstrak data profil dengan aman
          final profileData = profileSnapshot.data!;
          final String name = profileData['nama'] ?? "Nama Pengguna";
          final String username = profileData['email'] ?? "username";
          final String? avatarUrl = profileData['gambar_profile'];
          final String role = (profileData['role'] ?? "user").toString().toLowerCase();

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 20),

                // ── HEADER PROFIL ──────────────────────────────────────────────
                GestureDetector(
                  onTap: () async {
                    final shouldRefresh = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const UbahProfilPage(),
                      ),
                    );

                    if (shouldRefresh == true && mounted) {
                      setState(() {
                        _profileFuture = _dashboardService.getUserProfile();
                      });
                    }
                  },
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: const Color(0xFF1E6AFB),
                        backgroundImage: avatarUrl != null
                            ? NetworkImage(avatarUrl)
                            : null,
                        child: avatarUrl == null
                            ? const Icon(
                                Icons.person,
                                size: 50,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF8C00),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF020C1B), width: 2),
                        ),
                        child: const Icon(
                          Icons.edit_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  username,
                  style: const TextStyle(color: Colors.white38, fontSize: 14),
                ),

                const SizedBox(height: 32),

                // ── PERSONAL SECTION (HANYA UNTUK USER & ADMIN) ─────────────────
                if (role == "user" || role == "admin") ...[
                  _buildSectionHeader("Personal"),
                  FutureBuilder<List<dynamic>>(
                    future: _devicesFuture,
                    builder: (context, deviceSnapshot) {
                      String subtitle = "Memuat...";
                      if (deviceSnapshot.connectionState ==
                          ConnectionState.done) {
                        if (deviceSnapshot.hasData) {
                          subtitle =
                              "${deviceSnapshot.data!.length} Perangkat Terdaftar";
                        } else {
                          subtitle = "Gagal memuat data";
                        }
                      }
                      return _buildSettingCard(
                        icon: Icons.laptop_mac_rounded,
                        title: "Perangkat Saya",
                        subtitle: subtitle,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const PerangkatSayaPage(),
                            ),
                          );
                          if (mounted) {
                            setState(() {
                              _devicesFuture = _authService.getUserDevices();
                            });
                          }
                        },
                      );
                    },
                  ),
                  _buildSettingCard(
                    icon: Icons.favorite_rounded,
                    title: "Favorit Saya",
                    subtitle: "Toko dan Layanan Tersimpan",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const FavoritPage(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                ],

                // ── PARTNERSHIP SECTION (HANYA UNTUK USER) ──────────────────────
                if (role == "user") ...[
                  _buildSectionHeader("Kemitraan"),
                  _buildSettingCard(
                    icon: Icons.handshake_rounded,
                    title: "Ajukan Kemitraan",
                    subtitle: "Gabung sebagai Owner Toko atau Teknisi",
                    onTap: () async {
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (context) => const Center(
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF8C00)),
                          ),
                        ),
                      );

                      final hasActiveTransaction = await _checkActiveTransaction();
                      final hasPendingAjuan = await _checkPendingAjuan();
                      final hasPendingTeknisi = await _checkPendingTeknisi();

                      if (context.mounted) {
                        Navigator.pop(context); // Tutup loading

                        if (hasPendingAjuan || hasPendingTeknisi) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Akses ditolak. Anda sudah memiliki pengajuan kemitraan yang sedang diproses."),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        } else if (hasActiveTransaction) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Akses ditolak. Pastikan Anda tidak memiliki pesanan (invoice) atau perangkat yang belum selesai diservis!"),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AjuanPartnershipPage(),
                            ),
                          );
                        }
                      }
                    },
                  ),
                  const SizedBox(height: 24),
                ],

                // ── OWNER SECTION (HANYA UNTUK OWNER TOKO) ──────────────────────
                if (role == "owner") ...[
                  _buildSectionHeader("Manajemen Toko"),
                  
                  // (Banner Peringatan Kriteria Aktif dihapus atas permintaan)

                  _buildSettingCard(
                    icon: Icons.add_business_rounded,
                    title: "Tambah Cabang",
                    subtitle: "Buka cabang teknisi baru",
                    onTap: () async {
                      if (_ownerToko != null) {
                        showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (context) => const Center(
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF8C00)),
                            ),
                          ),
                        );

                        final hasPendingCabang = await _checkPendingCabang();

                        if (context.mounted) {
                          Navigator.pop(context); // Tutup loading

                          // Cek kriteria aktif cabang utama sebelum bisa tambah cabang
                          if (_mainBranchDetail != null) {
                            final kriteria = _mainBranchDetail!['kriteria_aktif'] as Map<String, dynamic>?;
                            if (kriteria != null) {
                              bool hasTeknisi = _hasSemuaCabangTeknisi;
                              bool hasCash = kriteria['has_cash'] == true;
                              bool hasJam = kriteria['has_jam_operasional'] == true;
                              bool hasProdukJasa = kriteria['has_produk'] == true || kriteria['has_jasa'] == true;

                              if (!hasTeknisi || !hasCash || !hasJam || !hasProdukJasa || hasPendingCabang) {
                                _showKriteriaDialog(hasTeknisi, hasCash, hasJam, hasProdukJasa, hasPendingCabang);
                                return; // Block eksekusi selanjutnya
                              }
                            }
                          }

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AjuanCabangOwnerPage(
                                idToko: _ownerToko!['id_toko'].toString(),
                                namaToko: _ownerToko!['nama_toko'],
                              ),
                            ),
                          );
                        }
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Memuat data toko, silakan tunggu...")),
                        );
                      }
                    },
                  ),
                  _buildSettingCard(
                    icon: Icons.store_mall_directory_rounded,
                    title: "Edit Toko Saya",
                    subtitle: "Atur informasi dan operasional toko",
                    onTap: () async {
                      if (_ownerToko != null) {
                        final updated = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EditTokoPage(toko: _ownerToko!),
                          ),
                        );
                        if (updated == true) {
                          _fetchOwnerToko();
                        }
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Memuat data toko, silakan tunggu...")),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 24),

                  // ── KONFIGURASI TOKO ─────────────────────────────────────────────
                  _buildSectionHeader("Konfigurasi Toko"),
                  _buildSettingCard(
                    icon: Icons.payments_rounded,
                    title: "Metode Pembayaran",
                    subtitle: "Atur Cash, QRIS, & VA untuk semua cabang",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const OwnerPengaturanPembayaranPage(),
                        ),
                      );
                    },
                  ),
                  _buildSettingCard(
                    icon: Icons.line_style_rounded,
                    title: "Tipe Antrian",
                    subtitle: "Atur Antrian Reguler & Express",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const OwnerPengaturanAntrianPage(),
                        ),
                      );
                    },
                  ),
                  _buildSettingCard(
                    icon: Icons.access_time_rounded,
                    title: "Jam Operasional",
                    subtitle: "Atur Jadwal Buka dan Tutup Cabang",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const OwnerJamOperasionalPage(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                ],

                // ── ACCOUNT CENTER ─────────────────────────────────────────────
                _buildSectionHeader("Account Center"),
                _buildSettingCard(
                  icon: Icons.person_outline_rounded,
                  title: "Ubah Profil",
                  onTap: () async {
                    final shouldRefresh = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const UbahProfilPage(),
                      ),
                    );

                    if (shouldRefresh == true && mounted) {
                      setState(() {
                        _profileFuture = _dashboardService.getUserProfile();
                      });
                    }
                  },
                ),
                _buildSettingCard(
                  icon: Icons.settings_suggest_outlined,
                  title: "Ubah Konfigurasi Akun",
                  onTap: () async {
                    final shouldRefresh = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const KonfigurasiPenggunaPage(),
                      ),
                    );

                    if (shouldRefresh == true && mounted) {
                      setState(() {
                        _profileFuture = _dashboardService.getUserProfile();
                      });
                    }
                  },
                ),

                const SizedBox(height: 32),

                // ── LOGOUT BUTTON ──────────────────────────────────────────────
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                    color: Colors.redAccent.withOpacity(0.05),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: TextButton.icon(
                      onPressed: _isLoggingOut ? null : _showLogoutConfirmation,
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: Colors.redAccent,
                        size: 20,
                      ),
                      label: const Text(
                        "Keluar Akun",
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          "Keluar Akun",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          "Apakah Anda yakin ingin keluar dari aplikasi TeknisiKu?",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("Batal", style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () async {
              if (_isLoggingOut) return;

              setState(() {
                _isLoggingOut = true;
              });

              try {
                // 1. Lakukan proses logout DULU sebelum menutup dialog
                await AuthService.logout();

                if (!mounted) return;

                // 2. Sekarang baru pindah halaman dan hapus semua stack
                // rootNavigator: true akan menutup dialog secara otomatis juga
                Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
                  '/login',
                  (route) => false,
                );
              } catch (e) {
                debugPrint("Logout UI Error: $e");
                if (mounted) {
                  Navigator.pop(dialogContext); // Tutup dialog jika error
                  setState(() => _isLoggingOut = false);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Gagal keluar, coba lagi.")),
                  );
                }
              }
            },
            child: const Text(
              "Keluar",
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              color: const Color(0xFFFF8C00),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingCard({
    required IconData icon,
    required String title,
    String? subtitle,
    Color? color,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: color ?? const Color(0xFF0A192F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF1E6AFB).withOpacity(0.1), // Background ikon biru transparan
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFF1E6AFB), size: 24),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          subtitle: subtitle != null
              ? Text(subtitle, style: const TextStyle(color: Colors.white30, fontSize: 12))
              : null,
          trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white30, size: 20),
        ),
      ),
    );
  }
}

