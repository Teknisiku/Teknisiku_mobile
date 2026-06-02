import 'dart:math';

import 'package:flutter/material.dart';
import 'package:teknisiku/service/daftar_cabang_service.dart';

class DaftarCabangPage extends StatefulWidget {
  const DaftarCabangPage({super.key});

  @override
  State<DaftarCabangPage> createState() => _DaftarCabangPageState();
}

class _DaftarCabangPageState extends State<DaftarCabangPage> {
  final DaftarCabangService _service = DaftarCabangService();
  final TextEditingController _searchController =
      TextEditingController();

  String _selectedFilter = "Terdekat";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Halaman Toko",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _service.getAllCabang(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final cabang = snapshot.data ?? [];

          if (cabang.isEmpty) {
            return const Center(
              child: Text(
                "Belum ada cabang",
                style: TextStyle(color: Colors.white),
              ),
            );
          }

          final filteredCabang = cabang.where((item) {
            final keyword =
                _searchController.text.toLowerCase();

            return (item['nama_cabang'] ?? '')
                    .toString()
                    .toLowerCase()
                    .contains(keyword) ||
                (item['alamat_lengkap'] ?? '')
                    .toString()
                    .toLowerCase()
                    .contains(keyword);
          }).toList();

          return Column(
            children: [
              // SEARCH
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(
                    color: Colors.white,
                  ),
                  decoration: InputDecoration(
                    hintText:
                        "Cari toko disini atau toko disini",
                    hintStyle: const TextStyle(
                      color: Colors.grey,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Colors.grey,
                    ),
                    filled: true,
                    fillColor:
                        const Color(0xFF0A192F),
                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (_) {
                    setState(() {});
                  },
                ),
              ),

              // FILTER
              SizedBox(
                height: 45,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                  ),
                  children: [
                    _buildFilterButton(
                        "Terdekat"),
                    _buildFilterButton(
                        "Disukai"),
                    _buildFilterButton(
                        "Terbaik"),
                    _buildFilterButton(
                        "Termurah"),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // GRID TOKO
              Expanded(
                child: GridView.builder(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 16,
                  ),
                  itemCount:
                      filteredCabang.length,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.55,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemBuilder:
                      (context, index) {
                    final item =
                        filteredCabang[index];

                    return InkWell(
                      onTap: () {
                        // Nanti detail cabang
                      },
                      child: Container(
                        decoration:
                            BoxDecoration(
                          color: const Color(
                              0xFF0A192F),
                          borderRadius:
                              BorderRadius.circular(
                                  20),
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Stack(
                              children: [
                                ClipRRect(
                                  borderRadius:
                                      const BorderRadius
                                          .vertical(
                                    top: Radius
                                        .circular(
                                            20),
                                  ),
                                  child:
                                      Image.network(
                                    item['gambar'] ??
                                        '',
                                    height: 140,
                                    width: double
                                        .infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (_, __,
                                            ___) {
                                      return Container(
                                        height:
                                            140,
                                        color: Colors
                                            .grey,
                                        child:
                                            const Center(
                                          child:
                                              Icon(
                                            Icons
                                                .store,
                                            color: Colors
                                                .white,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),

                                Positioned(
                                  top: 10,
                                  right: 10,
                                  child: IconButton(
                                    onPressed: () {
                                      print("Love ditekan");
                                    },
                                    icon: const Icon(
                                      Icons.favorite_border,
                                      color: Colors.red,
                                    ),
                                  ),
                                ),
                                // Positioned(
                                //   top: 10,
                                //   right: 10,
                                //   child: StatefulBuilder(
                                //     builder: (context, setHeartState) {
                                //       bool isFavorite = false;

                                //       return GestureDetector(
                                //         onTap: () {
                                //           setHeartState(() {
                                //             isFavorite = !isFavorite;
                                //           });
                                //         },
                                //         child: Container(
                                //           width: 45,
                                //           height: 45,
                                //           decoration: const BoxDecoration(
                                //             color: Colors.white,
                                //             shape: BoxShape.circle,
                                //           ),
                                //           child: Icon(
                                //             isFavorite
                                //                 ? Icons.favorite
                                //                 : Icons.favorite_border,
                                //             color: Colors.red,
                                //           ),
                                //         ),
                                //       );
                                //     },
                                //   ),
                                // ),
                              ],
                            ),

                            Padding(
                              padding:
                                  const EdgeInsets
                                      .all(10),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment
                                        .start,
                                children: [
                                  Container(
                                    padding:
                                        const EdgeInsets
                                            .symmetric(
                                      horizontal:
                                          8,
                                      vertical:
                                          3,
                                    ),
                                    decoration:
                                        BoxDecoration(
                                      color: Colors
                                          .orange
                                          .withOpacity(
                                              0.2),
                                      borderRadius:
                                          BorderRadius
                                              .circular(
                                                  20),
                                    ),
                                    child:
                                        const Text(
                                      "Disukai",
                                      style:
                                          TextStyle(
                                        color: Colors
                                            .orange,
                                        fontSize:
                                            10,
                                      ),
                                    ),
                                  ),

                                  const SizedBox(
                                      height: 8),

                                  Text(
                                    item['nama_cabang'] ??
                                        '-',
                                    maxLines: 2,
                                    overflow:
                                        TextOverflow
                                            .ellipsis,
                                    style:
                                        const TextStyle(
                                      color: Colors
                                          .white,
                                      fontWeight:
                                          FontWeight
                                              .bold,
                                      fontSize:
                                          14,
                                    ),
                                  ),

                                  const SizedBox(
                                      height: 6),

                                  Text(
                                    item['alamat_lengkap'] ??
                                        '-',
                                    maxLines: 1,
                                    overflow:
                                        TextOverflow
                                            .ellipsis,
                                    style:
                                        const TextStyle(
                                      color: Colors
                                          .grey,
                                      fontSize:
                                          11,
                                    ),
                                  ),

                                  const SizedBox(
                                      height: 10),
                                  
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.star,
                                        color: Color(0xFFFFB800),
                                        size: 16,
                                      ),

                                      const SizedBox(width: 4),

                                      Text(
                                        (4 + Random().nextDouble())
                                            .toStringAsFixed(1),
                                        style: const TextStyle(
                                          color: Color(0xFFFFB800),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),

                                      const SizedBox(width: 8),

                                      const Text(
                                        "|",
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 12,
                                        ),
                                      ),

                                      const SizedBox(width: 8),

                                      const Icon(
                                        Icons.location_on,
                                        color: Colors.grey,
                                        size: 14,
                                      ),

                                       const SizedBox(width: 2),

                                      Expanded(
                                        child: Text(
                                          "${Random().nextInt(4) + 1}.${Random().nextInt(9)} km",
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                      ],
                                    ),

                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterButton(
      String label) {
    final selected =
        _selectedFilter == label;

    return Padding(
      padding:
          const EdgeInsets.only(right: 10),
      child: ElevatedButton(
        onPressed: () {
          setState(() {
            _selectedFilter = label;
          });
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: selected
              ? const Color(0xFF2D7CFF)
              : const Color(0xFF0A192F),
          foregroundColor:
              Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(12),
          ),
        ),
        child: Text(label),
      ),
    );
  }
}