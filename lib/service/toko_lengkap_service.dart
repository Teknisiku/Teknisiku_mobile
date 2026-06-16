import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TokoLengkapService {
  static final TokoLengkapService _instance = TokoLengkapService._internal();
  factory TokoLengkapService() => _instance;
  TokoLengkapService._internal();

  final _supabase = Supabase.instance.client;

  Future<Map<String, dynamic>?> getTokoByUserId(String userId) async {
    try {
      // Toko tidak punya id_user langsung, kepemilikan ada di tabel 'cabang' (id_owner)
      final branchData = await _supabase
          .from('cabang')
          .select('id_toko, toko(*)')
          .eq('id_owner', userId)
          .limit(1)
          .maybeSingle();
      
      if (branchData != null && branchData['toko'] != null) {
        return branchData['toko'] as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint("Error getTokoByUserId: $e");
      return null;
    }
  }

  // ─── DUMMY DATA BRAND LAPTOP ──────────────────────────────────────────────
  static final List<Map<String, dynamic>> _dummyBrands = [
    {'id': '1', 'nama': 'Lenovo', 'logo': 'assets/brands/lenovo.png'},
    {'id': '2', 'nama': 'Asus', 'logo': 'assets/brands/asus.png'},
    {'id': '3', 'nama': 'HP', 'logo': 'assets/brands/hp.png'},
    {'id': '4', 'nama': 'Apple', 'logo': 'assets/brands/apple.png'},
    {'id': '5', 'nama': 'Acer', 'logo': 'assets/brands/acer.png'},
    {'id': '6', 'nama': 'Dell', 'logo': 'assets/brands/dell.png'},
    {'id': '7', 'nama': 'MSI', 'logo': 'assets/brands/msi.png'},
    {'id': '8', 'nama': 'Axioo', 'logo': 'assets/brands/axioo.png'},
  ];

  // ─── DUMMY DATA TOKO (Sudah ditambahkan URL Gambar) ───────────────────────
  static final List<Map<String, dynamic>> _dummyToko = [
    {
      'id': '1',
      'nama': 'HP Service Center Semarang',
      'rating': 4.5,
      'review_count': 153,
      'toko_tersedia': 15,
      // Gambar laptop/office dari internet agar mirip desain aslimu
      'foto_url': 'https://images.unsplash.com/photo-1593642632823-8f785ba67e45?auto=format&fit=crop&w=600&q=80',
      'is_favorit': true,
      'brand_focus': 'HP',
      'jarak_km': 2.5,
      'harga_estimasi': 150000,
    },
    {
      'id': '2',
      'nama': 'ASUS Service Center Semarang',
      'rating': 4.5,
      'review_count': 233,
      'toko_tersedia': 18,
      'foto_url': 'https://images.unsplash.com/photo-1603302576837-37561b2e2302?auto=format&fit=crop&w=600&q=80',
      'is_favorit': false,
      'brand_focus': 'Asus',
      'jarak_km': 1.2,
      'harga_estimasi': 200000,
    },
    {
      'id': '3',
      'nama': 'Apple Service Center Semarang',
      'rating': 4.8,
      'review_count': 280,
      'toko_tersedia': 8,
      'foto_url': 'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?auto=format&fit=crop&w=600&q=80',
      'is_favorit': true,
      'brand_focus': 'Apple',
      'jarak_km': 4.0,
      'harga_estimasi': 500000,
    },
  ];

  static const List<String> filterOptions = [
    'Terdekat',
    'Populer',
    'Terbaik',
    'Termurah',
  ];

  // ─── METHODS ──────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getBrands() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List<Map<String, dynamic>>.from(_dummyBrands);
  }

  Future<List<Map<String, dynamic>>> getAllToko() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return List<Map<String, dynamic>>.from(_dummyToko);
  }

  Future<List<Map<String, dynamic>>> searchToko(String query) async {
    final allToko = await getAllToko();
    if (query.trim().isEmpty) return allToko;
    return allToko
        .where((t) =>
            t['nama'].toString().toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getTokoFiltered(String filter, {String? brandId}) async {
    final allToko = await getAllToko();
    List<Map<String, dynamic>> filteredList = List.from(allToko);

    if (brandId != null && brandId.isNotEmpty) {
      final brand = _dummyBrands.firstWhere((b) => b['id'] == brandId, orElse: () => {});
      if (brand.isNotEmpty) {
        filteredList = filteredList.where((t) => t['brand_focus'] == brand['nama']).toList();
      }
    }

    switch (filter) {
      case 'Terdekat':
        filteredList.sort((a, b) => (a['jarak_km'] as double).compareTo(b['jarak_km'] as double));
        break;
      case 'Populer':
        filteredList.sort((a, b) => (b['review_count'] as int).compareTo(a['review_count'] as int));
        break;
      case 'Terbaik':
        filteredList.sort((a, b) => (b['rating'] as double).compareTo(a['rating'] as double));
        break;
      case 'Termurah':
        filteredList.sort((a, b) => (a['harga_estimasi'] as int).compareTo(b['harga_estimasi'] as int));
        break;
    }
    return filteredList;
  }
}