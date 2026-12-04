import 'package:flutter/material.dart';

import '../models/product_model.dart';
import '../services/product_service.dart';
import '../services/cart_service.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';

class CategoriesScreen extends StatefulWidget {
  final CartService cartService;
  final Set<int> favoriteIds;
  final Future<void> Function(int) onFavoriteTap;

  const CategoriesScreen({
    super.key,
    required this.cartService,
    required this.favoriteIds,
    required this.onFavoriteTap,
  });

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  static const Color black = Color(0xFF171717);
  static const Color gold = Color(0xFFC5A46D);

  final ProductService productService = ProductService();
  final TextEditingController searchController = TextEditingController();

  late Future<List<dynamic>> categoriesFuture;
  late Future<List<dynamic>> productsFuture;

  String? selectedCategory;
  String? selectedSubcategory;
  String searchQuery = '';

  final Map<String, IconData> categoryIcons = {
    'سکه': Icons.monetization_on,
    'اسکناس': Icons.payments,
    'تمبر': Icons.mail,
    'اشیای قدیمی': Icons.watch,
  };

  @override
  void initState() {
    super.initState();
    categoriesFuture = productService.getCategories();
    productsFuture = productService.getProducts();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> refreshData() async {
    setState(() {
      categoriesFuture = productService.getCategories();
      productsFuture = productService.getProducts();
    });

    try {
      await Future.wait([categoriesFuture, productsFuture]);
    } catch (_) {}
  }

  List<dynamic> filterProducts(List<dynamic> products) {
    return products.where((product) {
      final category = product['category']?.toString() ?? '';
      final name = product['name']?.toString().toLowerCase() ?? '';
      final description =
          product['description']?.toString().toLowerCase() ?? '';

      final matchesCategory =
          selectedCategory == null ||
          category == selectedCategory ||
          category.startsWith('$selectedCategory -');

      final matchesSubcategory =
          selectedSubcategory == null ||
          category == '$selectedCategory - $selectedSubcategory';

      final query = searchQuery.trim().toLowerCase();

      final matchesSearch =
          query.isEmpty ||
          name.contains(query) ||
          category.toLowerCase().contains(query) ||
          description.contains(query);

      return matchesCategory && matchesSubcategory && matchesSearch;
    }).toList();
  }

  Widget buildCategoryCard(Map<String, dynamic> category) {
    final name = category['name']?.toString() ?? '';
    final isSelected = selectedCategory == name;
    final icon = categoryIcons[name] ?? Icons.category;

    return InkWell(
      onTap: () {
        setState(() {
          selectedCategory = name;
          selectedSubcategory = null;
          searchController.clear();
          searchQuery = '';
        });
      },
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? black : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? gold : gold.withValues(alpha: 0.35),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 31, color: isSelected ? gold : black),
            const SizedBox(height: 9),
            Text(
              name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isSelected ? gold : black,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildSubcategories(Map<String, dynamic> category) {
    final subcategories = List<String>.from(category['subcategories'] ?? []);

    if (subcategories.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 23),
        const Text(
          'زیر‌دسته‌ها',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: black,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: [
            ChoiceChip(
              label: const Text('همه'),
              selected: selectedSubcategory == null,
              selectedColor: black,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: selectedSubcategory == null ? gold : black,
                fontWeight: FontWeight.w600,
              ),
              onSelected: (_) {
                setState(() {
                  selectedSubcategory = null;
                });
              },
            ),
            ...subcategories.map(
              (subcategory) => ChoiceChip(
                label: Text(subcategory),
                selected: selectedSubcategory == subcategory,
                selectedColor: black,
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                  color: selectedSubcategory == subcategory ? gold : black,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) {
                  setState(() {
                    selectedSubcategory = subcategory;
                  });
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget buildProducts(List<dynamic> products) {
    final filteredProducts = filterProducts(products);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 25),
        Row(
          children: [
            const Expanded(
              child: Text(
                'محصولات این دسته',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: black,
                ),
              ),
            ),
            Text(
              '${filteredProducts.length} محصول',
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (filteredProducts.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              children: [
                Icon(Icons.inventory_2_outlined, size: 43, color: gold),
                SizedBox(height: 12),
                Text(
                  'محصولی در این دسته پیدا نشد.',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filteredProducts.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemBuilder: (context, index) {
              final product = Map<String, dynamic>.from(
                filteredProducts[index],
              );
              final model = ProductModel.fromJson(product);

              return ProductCard(
                name: product['name']?.toString() ?? 'بدون نام',
                price: '${product['price'] ?? 'نامشخص'} تومان',
                icon: categoryIcons[selectedCategory] ?? Icons.category,
                isFavorite: widget.favoriteIds.contains(model.id),
                onFavoriteTap: () => widget.onFavoriteTap(model.id),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ProductDetailScreen(
                        product: model,
                        cartService: widget.cartService,
                      ),
                    ),
                  );
                },
              );
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: gold,
      onRefresh: refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: black,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'دنیای کلکسیون کالکتو',
                    style: TextStyle(
                      color: gold,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'مجموعه‌ای از کالاهای خاص، تاریخی و ارزشمند',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 1.7,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'دسته‌بندی اصلی',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: black,
              ),
            ),
            const SizedBox(height: 14),
            FutureBuilder<List<dynamic>>(
              future: categoriesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(25),
                      child: CircularProgressIndicator(color: gold),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      children: [
                        const Text('دریافت دسته‌بندی‌ها ناموفق بود.'),
                        TextButton(
                          onPressed: refreshData,
                          child: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  );
                }

                final categories = snapshot.data ?? [];

                if (categories.isEmpty) {
                  return const Text('دسته‌بندی‌ای ثبت نشده است.');
                }

                if (selectedCategory == null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted || selectedCategory != null) return;
                    setState(() {
                      selectedCategory = categories.first['name']?.toString();
                    });
                  });
                }

                final selected = categories.where(
                  (item) => item['name'] == selectedCategory,
                );

                return Column(
                  children: [
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: categories.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1.35,
                          ),
                      itemBuilder: (context, index) {
                        return buildCategoryCard(
                          Map<String, dynamic>.from(categories[index]),
                        );
                      },
                    ),
                    if (selected.isNotEmpty)
                      buildSubcategories(
                        Map<String, dynamic>.from(selected.first),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            TextField(
              controller: searchController,
              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'جستجو در این دسته...',
                prefixIcon: const Icon(Icons.search, color: gold),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          searchController.clear();
                          setState(() {
                            searchQuery = '';
                          });
                        },
                        icon: const Icon(Icons.close),
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            FutureBuilder<List<dynamic>>(
              future: productsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(30),
                      child: CircularProgressIndicator(color: gold),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: refreshData,
                      child: const Text('خطا در دریافت محصولات؛ تلاش مجدد'),
                    ),
                  );
                }

                return buildProducts(snapshot.data ?? []);
              },
            ),
          ],
        ),
      ),
    );
  }
}
