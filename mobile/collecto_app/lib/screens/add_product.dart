import 'package:flutter/material.dart';

import '../services/product_service.dart';

class AddProductPage extends StatefulWidget {
  final String accessToken;

  const AddProductPage({super.key, required this.accessToken});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  static const Color black = Color(0xFF171717);
  static const Color gold = Color(0xFFC5A46D);
  static const Color cream = Color(0xFFF5F1E8);

  final _formKey = GlobalKey<FormState>();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController quantityController = TextEditingController();

  late final ProductService productService;

  List<Map<String, dynamic>> categories = [];

  String? selectedCategory;
  String? selectedSubcategory;

  bool isLoading = false;
  bool isLoadingCategories = true;

  @override
  void initState() {
    super.initState();
    productService = ProductService(accessToken: widget.accessToken);
    loadCategories();
  }

  Future<void> loadCategories() async {
    try {
      final result = await productService.getCategories();

      final loadedCategories = result
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();

      if (!mounted) return;

      setState(() {
        categories = loadedCategories;

        if (categories.isNotEmpty) {
          selectedCategory = categories.first['name'] as String;

          final subcategories = List<String>.from(
            categories.first['subcategories'] ?? [],
          );

          selectedSubcategory = subcategories.isNotEmpty
              ? subcategories.first
              : null;
        }

        isLoadingCategories = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoadingCategories = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در دریافت دسته‌بندی‌ها: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  List<String> get currentSubcategories {
    final category = categories.where(
      (item) => item['name'] == selectedCategory,
    );

    if (category.isEmpty) return [];

    return List<String>.from(category.first['subcategories'] ?? []);
  }

  InputDecoration fieldDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: black),
      prefixIcon: Icon(icon, color: gold),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: gold),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: gold.withValues(alpha: 0.5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: black, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
    );
  }

  Future<void> saveProduct() async {
    if (isLoading) return;

    if (!_formKey.currentState!.validate()) return;

    if (selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('دسته‌بندی را انتخاب کنید'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (currentSubcategories.isNotEmpty && selectedSubcategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('زیر‌دسته را انتخاب کنید'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final categoryValue = selectedSubcategory == null
          ? selectedCategory!
          : '$selectedCategory - $selectedSubcategory';

      await productService.addProduct(
        name: nameController.text.trim(),
        category: categoryValue,
        description: descriptionController.text.trim(),
        price: int.parse(priceController.text.trim()),
        quantity: int.parse(quantityController.text.trim()),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('محصول با موفقیت ثبت شد'),
          backgroundColor: black,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در ثبت محصول: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: cream,
        appBar: AppBar(
          title: const Text(
            'افزودن محصول',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          backgroundColor: black,
          foregroundColor: gold,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: black,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.inventory_2, color: gold, size: 30),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'اطلاعات محصول جدید',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                TextFormField(
                  controller: nameController,
                  decoration: fieldDecoration(
                    label: 'نام محصول',
                    icon: Icons.inventory_2,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'نام محصول را وارد کنید';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                if (isLoadingCategories)
                  const Center(child: CircularProgressIndicator(color: gold))
                else if (categories.isEmpty)
                  OutlinedButton.icon(
                    onPressed: loadCategories,
                    icon: const Icon(Icons.refresh),
                    label: const Text('دریافت مجدد دسته‌بندی‌ها'),
                  )
                else ...[
                  DropdownButtonFormField<String>(
                    initialValue: selectedCategory,
                    decoration: fieldDecoration(
                      label: 'دسته‌بندی اصلی',
                      icon: Icons.category,
                    ),
                    items: categories.map((category) {
                      final name = category['name'] as String;

                      return DropdownMenuItem<String>(
                        value: name,
                        child: Text(name),
                      );
                    }).toList(),
                    onChanged: isLoading
                        ? null
                        : (value) {
                            if (value == null) return;

                            setState(() {
                              selectedCategory = value;

                              final category = categories.firstWhere(
                                (item) => item['name'] == value,
                              );

                              final subcategories = List<String>.from(
                                category['subcategories'] ?? [],
                              );

                              selectedSubcategory = subcategories.isNotEmpty
                                  ? subcategories.first
                                  : null;
                            });
                          },
                  ),
                  const SizedBox(height: 16),
                  if (currentSubcategories.isNotEmpty)
                    DropdownButtonFormField<String>(
                      initialValue: selectedSubcategory,
                      decoration: fieldDecoration(
                        label: 'زیر‌دسته',
                        icon: Icons.account_tree_outlined,
                      ),
                      items: currentSubcategories.map((subcategory) {
                        return DropdownMenuItem<String>(
                          value: subcategory,
                          child: Text(subcategory),
                        );
                      }).toList(),
                      onChanged: isLoading
                          ? null
                          : (value) {
                              setState(() {
                                selectedSubcategory = value;
                              });
                            },
                    ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: fieldDecoration(
                    label: 'توضیحات محصول',
                    icon: Icons.description,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: fieldDecoration(
                    label: 'قیمت (تومان)',
                    icon: Icons.attach_money,
                  ),
                  validator: (value) {
                    final price = int.tryParse(value?.trim() ?? '');

                    if (price == null || price <= 0) {
                      return 'قیمت معتبر وارد کنید';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  decoration: fieldDecoration(
                    label: 'تعداد موجودی',
                    icon: Icons.numbers,
                  ),
                  validator: (value) {
                    final quantity = int.tryParse(value?.trim() ?? '');

                    if (quantity == null || quantity < 0) {
                      return 'تعداد معتبر وارد کنید';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed:
                      isLoading || isLoadingCategories || categories.isEmpty
                      ? null
                      : saveProduct,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: black,
                    foregroundColor: gold,
                    disabledBackgroundColor: Colors.grey,
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 2,
                  ),
                  child: isLoading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            color: gold,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'ثبت محصول',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
