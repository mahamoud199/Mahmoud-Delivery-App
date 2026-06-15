import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/services/cart_provider.dart';
import 'package:mahmoud_delivery/services/favorites_provider.dart';
import 'package:mahmoud_delivery/utils/smart_image.dart';
import 'package:mahmoud_delivery/screens/cart_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;
  final String restaurantName;

  const ProductDetailScreen({
    super.key,
    required this.product,
    required this.restaurantName,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _quantity = 1;
  final _notesController = TextEditingController();


  final List<Map<String, dynamic>> _extras = [
    {'name': 'جبنة إضافية', 'price': 5.0, 'selected': false},
    {'name': 'صوص خاص', 'price': 3.0, 'selected': false},
    {'name': 'بهارات حارة', 'price': 2.0, 'selected': false},
    {'name': 'خضار إضافية', 'price': 4.0, 'selected': false},
  ];

  double get _extrasTotal => _extras
      .where((e) => e['selected'] as bool)
      .fold(0.0, (sum, e) => sum + (e['price'] as double));

  double get _totalPrice => (widget.product.price + _extrasTotal) * _quantity;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Hero Image App Bar
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            actions: [
              Consumer<FavoritesProvider>(
                builder: (context, favProvider, _) {
                  final isFav = favProvider.isFavorite(widget.product.id);
                  return IconButton(
                    icon: Icon(
                      isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: isFav ? Colors.red : Colors.white,
                    ),
                    onPressed: () => favProvider.toggleFavorite(widget.product.id),
                  );
                },
              ),
              Consumer<CartProvider>(
                builder: (context, cart, child) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.shopping_cart, color: Colors.white),
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())),
                      ),
                      if (cart.itemCount > 0)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: AppTheme.dangerColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                            child: Text(
                              '${cart.itemCount}',
                              style: const TextStyle(color: Colors.white, fontSize: 10),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image(
                    image: getSmartImageProvider(widget.product.imageUrl),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      child: const Icon(Icons.fastfood, size: 100, color: AppTheme.primaryColor),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.3),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.5),
                        ],
                      ),
                    ),
                  ),
                  // Price badge
                  Positioned(
                    bottom: 20,
                    left: 20,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${widget.product.price.toStringAsFixed(0)} ج.س',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name & Restaurant
                  Text(
                    widget.product.name,
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.store_rounded, size: 14, color: AppTheme.subTextColor),
                      const SizedBox(width: 4),
                      Text(
                        widget.restaurantName,
                        style: const TextStyle(color: AppTheme.subTextColor, fontSize: 14),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Description
                  Text(
                    widget.product.description,
                    style: const TextStyle(fontSize: 16, color: AppTheme.subTextColor, height: 1.6),
                  ),
                  const SizedBox(height: 24),

                  // Extras
                  const Text('الإضافات (اختياري)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  ..._extras.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final extra = entry.value;
                    return _buildExtraItem(idx, extra);
                  }),

                  const SizedBox(height: 24),
                  // Notes
                  const Text('ملاحظات خاصة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notesController,
                    decoration: InputDecoration(
                      hintText: 'مثال: بدون بصل، صوص إضافي، حار جداً...',
                      filled: true,
                      fillColor: Theme.of(context).cardColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    maxLines: 3,
                  ),

                  const SizedBox(height: 32),
                  // Quantity selector
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildQuantityButton(Icons.remove, () {
                          if (_quantity > 1) setState(() => _quantity--);
                        }),
                        Container(
                          width: 60,
                          alignment: Alignment.center,
                          child: Text(
                            '$_quantity',
                            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                          ),
                        ),
                        _buildQuantityButton(Icons.add, () {
                          setState(() => _quantity++);
                        }),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, -5))],
        ),
        child: ElevatedButton(
          onPressed: () {
            Provider.of<CartProvider>(context, listen: false).addItem(
              widget.product.id,
              widget.product.name,
              widget.product.price + _extrasTotal,
              widget.restaurantName,
              widget.product.imageUrl,
            );
            // Add multiple quantity items
            for (int i = 1; i < _quantity; i++) {
              Provider.of<CartProvider>(context, listen: false).addItem(
                widget.product.id,
                widget.product.name,
                widget.product.price + _extrasTotal,
                widget.restaurantName,
                widget.product.imageUrl,
              );
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('تمت إضافة $_quantity ${widget.product.name} للسلة ✓'),
                backgroundColor: AppTheme.successColor,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.shopping_cart_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Text(
                'إضافة للسلة - ${_totalPrice.toStringAsFixed(0)} ج.س',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExtraItem(int index, Map<String, dynamic> extra) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _extras[index]['selected'] = !_extras[index]['selected'];
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: extra['selected'] as bool
              ? AppTheme.primaryColor.withValues(alpha: 0.08)
              : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: extra['selected'] as bool
                ? AppTheme.primaryColor
                : Theme.of(context).dividerColor,
          ),
        ),
        child: Row(
          children: [
            Icon(
              extra['selected'] as bool ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              color: extra['selected'] as bool ? AppTheme.primaryColor : Colors.grey,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(extra['name'], style: const TextStyle(fontSize: 15)),
            ),
            Text(
              '+${(extra['price'] as double).toStringAsFixed(0)} ج.س',
              style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuantityButton(IconData icon, VoidCallback onPressed) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: IconButton(
        icon: Icon(icon, color: AppTheme.primaryColor),
        onPressed: onPressed,
      ),
    );
  }
}

