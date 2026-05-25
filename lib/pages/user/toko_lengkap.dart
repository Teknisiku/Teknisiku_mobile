# toko_lengkap.dart

```dart
import 'package:flutter/material.dart';

class TokoLengkapPage extends StatefulWidget {
  const TokoLengkapPage({super.key});

  @override
  State<TokoLengkapPage> createState() => _TokoLengkapPageState();
}

class _TokoLengkapPageState extends State<TokoLengkapPage> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = "Terdekat";

  final List<String> filters = [
    "Terdekat",
    "Populer",
    "Terbaik",
    "Termurah",
  ];

  final List<Map<String, dynamic>> brands = [
    {
      "name": "Lenovo",
      "logo": "https://upload.wikimedia.org/wikipedia/commons/0/05/Lenovo_logo_2015.svg",
    },
    {
      "name": "ASUS",
      "logo": "https://upload.wikimedia.org/wikipedia/commons/2/2e/ASUS_Logo.svg",
    },
    {
      "name": "Acer",
      "logo": "https://upload.wikimedia.org/wikipedia/commons/0/00/Acer_2011.svg",
    },
    {
      "name": "HP",
      "logo": "https://upload.wikimedia.org/wikipedia/commons/a/ad/HP_logo_2012.svg",
    },
    {
      "name": "MSI",
      "logo": "https://upload.wikimedia.org/wikipedia/commons/9/95/MSI_logo.svg",
    },
    {
      "name": "Dell",
      "logo": "https://upload.wikimedia.org/wikipedia/commons/1/18/Dell_logo_2016.svg",
    },
  ];

  final List<Map<String, dynamic>> shops = [
    {
      "name": "HP Service Center",
      "image": "https://images.unsplash.com/photo-1593642632823-8f785ba67e45?q=80&w=800",
      "location": "Semarang Tengah",
      "rating": "4.8",
      "distance": "1.2 km",
    },
    {
      "name": "ASUS Official Repair",
      "image": "https://images.unsplash.com/photo-1517336714739-489689fd1ca8?q=80&w=800",
      "location": "Tembalang",
      "rating": "4.7",
      "distance": "2.5 km",
    },
    {
      "name": "Lenovo Care",
      "image": "https://images.unsplash.com/photo-1496181133206-80ce9b88a853?q=80&w=800",
      "location": "Pedurungan",
      "rating": "4.9",
      "distance": "3.1 km",
    },
    {
      "name": "MSI Gaming Service",
      "image": "https://images.unsplash.com/photo-1525547719571-a2d4ac8945e2?q=80&w=800",
      "location": "Banyumanik",
      "rating": "4.6",
      "distance": "4.4 km",
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24),
            ),
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
                color: Colors.white,
                size: 16,
              ),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: const Text(
          "Halaman Toko",
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),

                const Text(
                  "Cari brand laptop anda",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 18),

                _buildBrandGrid(),

                const SizedBox(height: 24),

                _buildSearchBar(),

                const SizedBox(height: 16),

                _buildFilterSection(),

                const SizedBox(height: 28),

                const Text(
                  "Daftar Cabang",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 16),

                _buildShopGrid(),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrandGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: brands.length + 1,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.78,
      ),
      itemBuilder: (context, index) {
        if (index == brands.length) {
          return _buildMoreBrandCard();
        }

        final brand = brands[index];

        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0A192F),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 58,
                height: 58,
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Image.network(
                  brand['logo'],
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                brand['name'],
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMoreBrandCard() {
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFF1E6AFB),
            width: 1.4,
          ),
        ),
        child: const Center(
          child: Text(
            "Lainnya...",
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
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
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: Colors.white),
        decoration: const InputDecoration(
          hintText: "Cari toko disini atau toko disini",
          hintStyle: TextStyle(color: Colors.grey),
          prefixIcon: Icon(Icons.search, color: Colors.grey),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildFilterSection() {
    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = _selectedFilter == filter;

          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedFilter = filter;
                });
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF1E6AFB)
                      : const Color(0xFF0A192F),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? Colors.transparent : Colors.white10,
                  ),
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.grey,
                    fontSize: 12,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildShopGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: shops.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 0.74,
      ),
      itemBuilder: (context, index) {
        final shop = shops[index];

        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0A192F),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    image: DecorationImage(
                      image: NetworkImage(shop['image']),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.only(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  top: 4,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shop['name'],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      shop['location'],
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: Color(0xFFFF8C00),
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          shop['rating'],
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.location_on,
                          color: Colors.grey,
                          size: 13,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          shop['distance'],
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
```

## Cara Pakai

Masukkan file ini ke:

```txt
lib/pages/user/toko_lengkap.dart
```

Lalu panggil:

```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => const TokoLengkapPage(),
  ),
);
```
