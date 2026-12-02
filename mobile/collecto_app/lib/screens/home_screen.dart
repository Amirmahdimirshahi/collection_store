import 'package:flutter/material.dart';

import '../models/product_model.dart';
import '../services/product_service.dart';
import '../services/cart_service.dart';
import '../services/favorite_service.dart';
import '../services/auth_service.dart';
import '../services/secure_storage_service.dart';
import '../widgets/category_item.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';
import 'cart_screen.dart';
import 'order_history_screen.dart';
import 'login_screen.dart';
import 'admin_products_screen.dart';
import 'admin_orders_screen.dart';
import 'favorites_screen.dart';

class HomePage extends StatefulWidget {
  final int userId;
  final String userName;
  final String phoneNumber;

  const HomePage({
    super.key,
    required this.userId,
    required this.userName,
    required this.phoneNumber,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ProductService productService = ProductService();
  final CartService cartService = CartService();
  final AuthService authService = AuthService();
  final SecureStorageService secureStorageService = SecureStorageService();
  final TextEditingController searchController = TextEditingController();

  late Future<List<dynamic>> productsFuture;

  int? userId;
  late String userName;
  late String phoneNumber;

  String userRole = 'guest';
  String accessToken = '';
  String searchQuery = '';

  int selectedIndex = 0;
  Set<int> favoriteIds = {};

  static const Color black = Color(0xFF171717);
  static const Color gold = Color(0xFFC5A46D);
  static const Color background = Color(0xFFF5F1E8);

  @override
  void initState() {
    super.initState();

    userId = widget.userId == 0 ? null : widget.userId;
    userName = widget.userName;
    phoneNumber = widget.phoneNumber;
    userRole = widget.userId == 0 ? 'guest' : 'user';

    productsFuture = productService.getProducts();
    restoreSession();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> restoreSession() async {
    try {
      final savedUser = await secureStorageService.getUserData();

      if (savedUser == null) return;

      final token = savedUser['access_token']?.toString() ?? '';

      if (token.isEmpty) return;

      final response = await authService.getCurrentUser(token);
      final serverUser = response['user'];

      if (serverUser is! Map) return;

      final restoredUser = Map<String, dynamic>.from(serverUser);
      final restoredId = int.tryParse(restoredUser['id']?.toString() ?? '');

      if (restoredId == null || !mounted) return;

      setState(() {
        userId = restoredId;
        userName =
            restoredUser['full_name']?.toString() ??
            savedUser['full_name']?.toString() ??
            'کاربر';
        phoneNumber =
            restoredUser['phone_number']?.toString() ??
            savedUser['phone_number']?.toString() ??
            '';
        userRole = restoredUser['role']?.toString() ?? 'customer';
        accessToken = token;
      });

      await loadFavoriteIds();
    } catch (error) {
      debugPrint('خطا در بازیابی حساب: $error');
    }
  }

  Future<void> refreshProducts() async {
    final newProductsFuture = productService.getProducts();

    if (!mounted) return;

    setState(() {
      productsFuture = newProductsFuture;
    });

    try {
      await newProductsFuture;
    } catch (_) {}
  }

  Future<void> loadFavoriteIds() async {
    if (accessToken.isEmpty) {
      if (!mounted) return;
      setState(() => favoriteIds.clear());
      return;
    }

    try {
      final service = FavoriteService(accessToken: accessToken);
      final favorites = await service.getFavorites();

      if (!mounted) return;

      setState(() {
        favoriteIds = favorites.map((product) => product.id).toSet();
      });
    } catch (error) {
      debugPrint('خطا در دریافت علاقه‌مندی‌ها: $error');
    }
  }

  Future<void> toggleFavorite(int productId) async {
    final loggedIn = await ensureLogin();

    if (!mounted || !loggedIn) return;

    final service = FavoriteService(accessToken: accessToken);
    final wasFavorite = favoriteIds.contains(productId);

    try {
      if (wasFavorite) {
        await service.removeFavorite(productId);
      } else {
        await service.addFavorite(productId);
      }

      if (!mounted) return;

      setState(() {
        if (wasFavorite) {
          favoriteIds.remove(productId);
        } else {
          favoriteIds.add(productId);
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasFavorite
                ? 'محصول از علاقه‌مندی‌ها حذف شد.'
                : 'محصول به علاقه‌مندی‌ها اضافه شد.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('عملیات انجام نشد: $error')));
    }
  }

  void updateUser(Map<String, dynamic> user) {
    setState(() {
      userId = int.parse(user['id'].toString());
      userName = user['full_name']?.toString() ?? 'کاربر';
      phoneNumber = user['phone_number']?.toString() ?? '';
      userRole = user['role']?.toString() ?? 'user';

      final newToken = user['access_token']?.toString() ?? '';

      if (newToken.isNotEmpty) {
        accessToken = newToken;
      }
    });

    loadFavoriteIds();
  }

  Future<bool> ensureLogin() async {
    if (userId != null && accessToken.isNotEmpty) {
      return true;
    }

    final user = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );

    if (!mounted || user == null) return false;

    updateUser(user);

    return accessToken.isNotEmpty;
  }

  Future<void> logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('خروج از حساب'),
        content: const Text(
          'آیا مطمئن هستید که می‌خواهید از حساب خود خارج شوید؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    await secureStorageService.clearUserData();

    if (!mounted) return;

    setState(() {
      userId = null;
      userName = 'مهمان';
      phoneNumber = '';
      userRole = 'guest';
      accessToken = '';
      favoriteIds.clear();
      selectedIndex = 0;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('با موفقیت از حساب خارج شدید.')),
    );
  }

  Future<void> openOrderHistory() async {
    final loggedIn = await ensureLogin();

    if (!mounted || !loggedIn) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            OrderHistoryScreen(userId: userId!, accessToken: accessToken),
      ),
    );
  }

  Future<void> openAdminPanel() async {
    if (userRole != 'admin') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('شما اجازه ورود به پنل مدیریت را ندارید.'),
        ),
      );
      return;
    }

    if (accessToken.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('توکن ورود مدیر موجود نیست. لطفاً دوباره وارد شوید.'),
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminProductsScreen(accessToken: accessToken),
      ),
    );

    if (mounted) await refreshProducts();
  }

  Future<void> openAdminOrders() async {
    if (userRole != 'admin') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('شما اجازه ورود به این بخش را ندارید.')),
      );
      return;
    }

    if (accessToken.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('توکن ورود مدیر موجود نیست. لطفاً دوباره وارد شوید.'),
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminOrdersScreen(accessToken: accessToken),
      ),
    );

    if (mounted) await refreshProducts();
  }

  IconData getCategoryIcon(String category) {
    switch (category) {
      case 'سکه':
        return Icons.monetization_on;
      case 'اسکناس':
        return Icons.payments;
      case 'تمبر':
        return Icons.mail;
      default:
        return Icons.watch;
    }
  }

  List<dynamic> filterProducts(List<dynamic> products) {
    if (searchQuery.trim().isEmpty) return products;

    final query = searchQuery.trim().toLowerCase();

    return products.where((product) {
      final name = product['name']?.toString().toLowerCase() ?? '';
      final category = product['category']?.toString().toLowerCase() ?? '';
      final description =
          product['description']?.toString().toLowerCase() ?? '';

      return name.contains(query) ||
          category.contains(query) ||
          description.contains(query);
    }).toList();
  }

  Future<void> onNavigationSelected(int index) async {
    if (index == 4) {
      final loggedIn = await ensureLogin();
      if (!mounted || !loggedIn) return;
    }

    if (index == 3) {
      final loggedIn = await ensureLogin();
      if (!mounted || !loggedIn) return;
      await loadFavoriteIds();
    }

    if (!mounted) return;

    setState(() {
      selectedIndex = index;
    });
  }

  Widget buildHomePage() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'به دنیای کلکسیون خوش آمدید',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'کالاهای خاص، تاریخی و ارزشمند را کشف کنید.',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: searchController,
              onChanged: (value) => setState(() => searchQuery = value),
              decoration: InputDecoration(
                hintText: 'جستجوی سکه، اسکناس، تمبر و ...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          searchController.clear();
                          setState(() => searchQuery = '');
                        },
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              'دسته‌بندی محصولات',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 100,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: const [
                  CategoryItem(title: 'سکه', icon: Icons.monetization_on),
                  CategoryItem(title: 'اسکناس', icon: Icons.payments),
                  CategoryItem(title: 'تمبر', icon: Icons.mail),
                  CategoryItem(title: 'اشیای قدیمی', icon: Icons.watch),
                ],
              ),
            ),
            const SizedBox(height: 25),
            Text(
              searchQuery.isEmpty ? 'محصولات منتخب' : 'نتایج جستجو',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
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
                    child: Column(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 40,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 10),
                        const Text('دریافت محصولات با خطا مواجه شد.'),
                        TextButton(
                          onPressed: refreshProducts,
                          child: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  );
                }

                final products = filterProducts(snapshot.data ?? []);

                if (products.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(25),
                      child: Text(
                        searchQuery.isEmpty
                            ? 'هنوز محصولی ثبت نشده است.'
                            : 'محصولی با این مشخصات پیدا نشد.',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ),
                  );
                }

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: products.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemBuilder: (context, index) {
                    final product = Map<String, dynamic>.from(products[index]);
                    final productModel = ProductModel.fromJson(product);
                    final category = product['category']?.toString() ?? '';

                    return ProductCard(
                      name: product['name']?.toString() ?? 'بدون نام',
                      price: '${product['price'] ?? 'نامشخص'} تومان',
                      icon: getCategoryIcon(category),
                      isFavorite: favoriteIds.contains(productModel.id),
                      onFavoriteTap: () => toggleFavorite(productModel.id),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ProductDetailScreen(
                              product: productModel,
                              cartService: cartService,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget buildAccountPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 25),
          const CircleAvatar(
            radius: 48,
            backgroundColor: black,
            child: Icon(Icons.person, size: 55, color: gold),
          ),
          const SizedBox(height: 18),
          Text(
            userName,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            phoneNumber,
            style: const TextStyle(fontSize: 15, color: Colors.grey),
          ),
          const SizedBox(height: 10),
          Chip(
            avatar: Icon(
              userRole == 'admin'
                  ? Icons.admin_panel_settings
                  : Icons.person_outline,
              color: Colors.white,
            ),
            label: Text(userRole == 'admin' ? 'مدیر فروشگاه' : 'کاربر عادی'),
            backgroundColor: black,
            labelStyle: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 25),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline, color: gold),
                  title: const Text('نام کاربر'),
                  subtitle: Text(userName),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.phone_outlined, color: gold),
                  title: const Text('شماره تلفن'),
                  subtitle: Text(phoneNumber),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.badge_outlined, color: gold),
                  title: const Text('شناسه کاربری'),
                  subtitle: Text(userId?.toString() ?? 'ثبت نشده'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: ListTile(
              leading: const Icon(Icons.receipt_long_outlined, color: gold),
              title: const Text(
                'تاریخچه سفارش‌ها',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text('مشاهده سفارش‌هایی که ثبت کرده‌اید'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: openOrderHistory,
            ),
          ),
          if (userRole == 'admin') ...[
            const SizedBox(height: 20),
            Card(
              child: ListTile(
                leading: const Icon(Icons.admin_panel_settings, color: gold),
                title: const Text(
                  'پنل مدیریت فروشگاه',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text('مدیریت محصولات و موجودی فروشگاه'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: openAdminPanel,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.receipt_long, color: gold),
                title: const Text(
                  'مدیریت سفارش‌ها',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text('مشاهده سفارش‌ها و تغییر وضعیت آن‌ها'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: openAdminOrders,
              ),
            ),
          ],
          const SizedBox(height: 20),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text(
                'خروج از حساب کاربری',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: const Text('خروج و ورود با حساب کاربری دیگر'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: logout,
            ),
          ),
          const SizedBox(height: 25),
          const Text(
            'کالکتو؛ دنیای کالاهای خاص و کلکسیونی',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget buildAssistantPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          Center(
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: black,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(Icons.auto_awesome, color: gold, size: 48),
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'دستیار هوشمند کالکتو',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          const Text(
            'همراه هوشمند شما در دنیای کالاهای کلکسیونی',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(height: 30),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.auto_awesome, color: gold),
                      SizedBox(width: 8),
                      Text(
                        'سلام! خوش آمدید',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'در آینده می‌توانید از من برای شناسایی کالاهای کلکسیونی، جست‌وجوی هوشمند، مقایسه محصولات و دریافت پیشنهاد متناسب با بودجه خود کمک بگیرید.',
                    style: TextStyle(fontSize: 14, height: 1.8),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: background,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'بخش دستیار هوشمند در حال آماده‌سازی است.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'قابلیت‌هایی که اضافه خواهند شد',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          buildAssistantFeature(
            Icons.search,
            'جست‌وجوی هوشمند',
            'پیدا کردن محصولات با توضیح ساده و طبیعی',
          ),
          buildAssistantFeature(
            Icons.compare_arrows,
            'مقایسه محصولات',
            'مقایسه ویژگی‌ها و قیمت کالاها',
          ),
          buildAssistantFeature(
            Icons.lightbulb_outline,
            'پیشنهاد هوشمند',
            'پیشنهاد کالا بر اساس علاقه و بودجه',
          ),
          buildAssistantFeature(
            Icons.monetization_on_outlined,
            'راهنمای کلکسیون',
            'کمک به شناخت و بررسی کالاهای کلکسیونی',
          ),
        ],
      ),
    );
  }

  Widget buildAssistantFeature(
    IconData icon,
    String title,
    String description,
  ) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: gold, size: 28),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(description),
      ),
    );
  }

  Widget buildCategoriesPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'دسته‌بندی محصولات',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'دسته موردنظر خود را انتخاب کنید.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 20),
          const Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              CategoryItem(title: 'سکه', icon: Icons.monetization_on),
              CategoryItem(title: 'اسکناس', icon: Icons.payments),
              CategoryItem(title: 'تمبر', icon: Icons.mail),
              CategoryItem(title: 'اشیای قدیمی', icon: Icons.watch),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildNavigationItem({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isSelected = selectedIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () => onNavigationSelected(index),
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 23, color: isSelected ? gold : Colors.white70),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? gold : Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildAssistantNavigationItem() {
    final isSelected = selectedIndex == 2;

    return Expanded(
      child: InkWell(
        onTap: () => onNavigationSelected(2),
        borderRadius: BorderRadius.circular(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: gold,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? Colors.white : gold,
                  width: isSelected ? 2 : 0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: gold.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(Icons.auto_awesome, color: black, size: 27),
            ),
            const SizedBox(height: 3),
            Text(
              'دستیار هوشمند',
              maxLines: 1,
              style: TextStyle(
                fontSize: 9,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? gold : Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildBottomNavigationBar() {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
        decoration: BoxDecoration(
          color: black,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            buildNavigationItem(
              index: 0,
              icon: selectedIndex == 0 ? Icons.home : Icons.home_outlined,
              label: 'خانه',
            ),
            buildNavigationItem(
              index: 1,
              icon: selectedIndex == 1
                  ? Icons.category
                  : Icons.category_outlined,
              label: 'دسته‌ها',
            ),
            buildAssistantNavigationItem(),
            buildNavigationItem(
              index: 3,
              icon: selectedIndex == 3 ? Icons.favorite : Icons.favorite_border,
              label: 'علاقه‌مندی',
            ),
            buildNavigationItem(
              index: 4,
              icon: selectedIndex == 4 ? Icons.person : Icons.person_outline,
              label: 'حساب من',
            ),
          ],
        ),
      ),
    );
  }

  Widget buildSelectedPage() {
    switch (selectedIndex) {
      case 1:
        return buildCategoriesPage();
      case 2:
        return buildAssistantPage();
      case 3:
        return FavoritesScreen(
          key: ValueKey('favorites-$accessToken'),
          accessToken: accessToken,
        );
      case 4:
        return buildAccountPage();
      default:
        return buildHomePage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: background,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: black,
          foregroundColor: Colors.white,
          title: const Text(
            'کالکتو',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.shopping_cart_outlined),
              onPressed: () async {
                final user = await Navigator.push<Map<String, dynamic>>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CartScreen(
                      cartService: cartService,
                      userId: userId ?? 0,
                      accessToken: accessToken,
                    ),
                  ),
                );

                if (!mounted) return;

                if (user != null) updateUser(user);

                await refreshProducts();
              },
            ),
          ],
        ),
        body: buildSelectedPage(),
        bottomNavigationBar: buildBottomNavigationBar(),
      ),
    );
  }
}
