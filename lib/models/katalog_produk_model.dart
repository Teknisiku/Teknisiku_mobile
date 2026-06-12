class KatalogProdukModel {
  final String idKatalogProduk;
  final String idCabang;
  final String namaProduk;
  final String deskripsi;
  final double estimasiHarga;
  final int stok;
  final String statusProduk;
  final String gambar;
  final String garansi;
  final List<String> subGambar; // ← TAMBAH INI

  KatalogProdukModel({
    required this.idKatalogProduk,
    required this.idCabang,
    required this.namaProduk,
    required this.deskripsi,
    required this.estimasiHarga,
    required this.stok,
    required this.statusProduk,
    required this.gambar,
    required this.garansi,
    this.subGambar = const [], // ← default kosong
  });

  factory KatalogProdukModel.fromJson(Map<String, dynamic> json) {
    // Parse sub_gambar dari response backend Express
    List<String> parseSubGambar = [];
    if (json['sub_gambar'] != null) {
      parseSubGambar = (json['sub_gambar'] as List)
          .map((e) => e?.toString() ?? '')
          .where((url) => url.isNotEmpty)
          .toList();
    }

    return KatalogProdukModel(
      idKatalogProduk: json['id_katalog_produk']?.toString() ?? '',
      idCabang: json['id_cabang']?.toString() ?? '',
      namaProduk: json['nama_produk'] ?? '',
      deskripsi: json['deskripsi'] ?? '',
      estimasiHarga: (json['estimasi_harga'] ?? 0).toDouble(),
      stok: json['stok'] ?? 0,
      statusProduk: json['status_produk'] ?? 'aktif',
      gambar: json['gambar'] ?? '',
      garansi: json['garansi'] ?? '',
      subGambar: parseSubGambar, // ← TAMBAH INI
    );
  }
}