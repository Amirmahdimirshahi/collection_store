import 'package:flutter/material.dart';

import '../services/cart_service.dart';
import '../services/order_service.dart';
import 'login_screen.dart';

class CartScreen extends StatefulWidget {
  final CartService cartService;
  final int userId;
  final String accessToken;

  const CartScreen({
    super.key,
    required this.cartService,
    required this.userId,
    required this.accessToken,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool isLoading = false;
  Map<String, dynamic>? loggedInUser;

  static const Color black = Color(0xFF171717);
  static const Color gold = Color(0xFFC5A46D);
  static const Color cream = Color(0xFFF5F1E8);

  Future<void> submitOrder() async {
    final items = widget.cartService.items;

    if (items.isEmpty || isLoading) return;

    setState(() {
      isLoading = true;
    });

    try {
      String token = widget.accessToken;
      int currentUserId = widget.userId;

      if (currentUserId == 0 || token.isEmpty) {
        final user = await Navigator.push<Map<String, dynamic>>(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );

        if (!mounted) return;

        if (user == null) return;

        loggedInUser = user;
        currentUserId = int.parse(user['id'].toString());
        token = user['access_token']?.toString() ?? '';
      }

      if (token.isEmpty) {
        throw Exception('توکن ورود دریافت نشد. دوباره وارد حساب شوید.');
      }

      final orderItems = items.map((item) {
        return {'product_id': item.product.id, 'quantity': item.quantity};
      }).toList();

      final orderService = OrderService(accessToken: token);
      final response = await orderService.createOrder(items: orderItems);

      widget.cartService.clearCart();

      if (!mounted) return;

      final order = response['order'];
      final orderId = order?['order_id'];

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('سفارش شما با موفقیت ثبت شد. شماره سفارش: $orderId'),
          backgroundColor: black,
        ),
      );

      Navigator.pop(context, loggedInUser);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ثبت سفارش ناموفق بود: $error'),
          backgroundColor: Colors.red.shade800,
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
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: cream,
        appBar: AppBar(
          title: const Text('سبد خرید'),
          centerTitle: true,
          backgroundColor: black,
          foregroundColor: gold,
        ),
        body: AnimatedBuilder(
          animation: widget.cartService,
          builder: (context, child) {
            final items = widget.cartService.items;

            if (items.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shopping_cart_outlined, size: 80, color: gold),
                    SizedBox(height: 16),
                    Text(
                      'سبد خرید شما خالی است',
                      style: TextStyle(
                        fontSize: 18,
                        color: black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];

                      return Card(
                        color: Colors.white,
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(color: gold.withValues(alpha: 0.35)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.inventory_2_outlined,
                                size: 40,
                                color: gold,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.product.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: black,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'قیمت: ${item.product.price} تومان',
                                      style: const TextStyle(
                                        color: Colors.black87,
                                      ),
                                    ),
                                    Text(
                                      'جمع: ${item.totalPrice} تومان',
                                      style: const TextStyle(
                                        color: gold,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        IconButton(
                                          onPressed: isLoading
                                              ? null
                                              : () {
                                                  widget.cartService
                                                      .decreaseQuantity(
                                                        item.product.id,
                                                      );
                                                },
                                          icon: const Icon(
                                            Icons.remove_circle_outline,
                                            color: gold,
                                          ),
                                        ),
                                        Text(
                                          '${item.quantity}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: black,
                                          ),
                                        ),
                                        IconButton(
                                          onPressed:
                                              isLoading ||
                                                  item.quantity >=
                                                      item.product.quantity
                                              ? null
                                              : () {
                                                  widget.cartService
                                                      .increaseQuantity(
                                                        item.product.id,
                                                      );
                                                },
                                          icon: const Icon(
                                            Icons.add_circle_outline,
                                            color: gold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: isLoading
                                    ? null
                                    : () {
                                        widget.cartService.removeProduct(
                                          item.product.id,
                                        );
                                      },
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: gold, width: 1.2)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'تعداد کل محصولات:',
                            style: TextStyle(color: black),
                          ),
                          Text(
                            '${widget.cartService.itemCount}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: black,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'مبلغ قابل پرداخت:',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: black,
                            ),
                          ),
                          Text(
                            '${widget.cartService.totalPrice} تومان',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: gold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : submitOrder,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: black,
                            foregroundColor: gold,
                            padding: const EdgeInsets.all(15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: isLoading
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    color: gold,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'ادامه و ثبت سفارش',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
