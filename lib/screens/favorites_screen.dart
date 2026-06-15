// ============================================================
// شاشة المفضلة (Favorites Screen)
// تعرض قائمة المنتجات التي أضافها المستخدم إلى المفضلة
// تستخدم FavoritesProvider لمزامنة حالة المفضلة في الوقت الفعلي
// ============================================================

import 'package:flutter/material.dart';                               // مكتبة Flutter الأساسية
import 'package:provider/provider.dart';                              // مكتبة Provider لإدارة الحالة والاستماع للتغييرات
import 'package:mahmoud_delivery/theme/app_theme.dart';               // ألوان وثيم التطبيق
import 'package:mahmoud_delivery/services/favorites_provider.dart';   // مزود حالة المفضلة
import 'package:mahmoud_delivery/models/app_models.dart';             // نموذج Product
import 'package:mahmoud_delivery/models/database_helper.dart';        // قاعدة البيانات المحلية SQLite
import 'package:mahmoud_delivery/utils/smart_image.dart';             // أداة الصور الذكية (شبكة/assets/ملف)
import 'package:mahmoud_delivery/screens/product_detail_screen.dart'; // شاشة تفاصيل المنتج

/// شاشة عرض المنتجات المفضلة للمستخدم
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper(); // مساعد قاعدة البيانات
  List<Product> _allProducts = [];          // جميع المنتجات من كل المطاعم
  Map<String, String> _restaurantNames = {}; // خريطة معرف المطعم ← اسمه
  bool _isLoading = true;                   // حالة التحميل الأولي

  @override
  void initState() {
    super.initState();
    _loadProducts(); // تحميل جميع المنتجات عند بدء الشاشة
  }

  /// تحميل جميع المنتجات من جميع المطاعم
  /// ثم تصفيتها لعرض المفضلة فقط عبر FavoritesProvider
  Future<void> _loadProducts() async {
    final restaurants = await _dbHelper.getRestaurants();
    List<Product> products = [];
    Map<String, String> names = {};

    for (var res in restaurants) {
      names[res.id] = res.name; // حفظ اسم كل مطعم في الخريطة
      final resProducts = await _dbHelper.getProducts(res.id);
      products.addAll(resProducts); // جمع منتجات كل المطاعم
    }

    setState(() {
      _allProducts = products;
      _restaurantNames = names;
      _isLoading = false; // انتهى التحميل
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المفضلة'),
        centerTitle: true,
      ),
      body: _isLoading
          // مؤشر تحميل أثناء جلب البيانات
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          // استخدام Consumer للاستماع لتغييرات المفضلة في الوقت الفعلي
          : Consumer<FavoritesProvider>(
              builder: (context, favoritesProvider, _) {
                final favIds = favoritesProvider.favoriteProductIds;
                // تصفية المنتجات لإظهار المفضلة فقط
                final favProducts = _allProducts.where((p) => favIds.contains(p.id)).toList();

                // حالة القائمة الفارغة
                if (favProducts.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.favorite_border_rounded, size: 80, color: Colors.grey.withValues(alpha: 0.5)),
                        const SizedBox(height: 16),
                        const Text(
                          'لا توجد منتجات في المفضلة',
                          style: TextStyle(color: AppTheme.subTextColor, fontSize: 18),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'اضغط على قلب أي منتج لإضافته هنا',
                          style: TextStyle(color: AppTheme.subTextColor, fontSize: 14),
                        ),
                      ],
                    ),
                  );
                }

                // قائمة المنتجات المفضلة
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  physics: const BouncingScrollPhysics(), // تأثير ارتداد عند التمرير
                  itemCount: favProducts.length,
                  itemBuilder: (context, index) {
                    final product = favProducts[index];
                    final restaurantName = _restaurantNames[product.restaurantId] ?? 'مطعم محمود';
                    return GestureDetector(
                      // الضغط على المنتج يفتح شاشة التفاصيل
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ProductDetailScreen(
                              product: product,
                              restaurantName: restaurantName,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            // صورة المنتج
                            ClipRRect(
                              borderRadius: const BorderRadius.horizontal(right: Radius.circular(16)),
                              child: Image(
                                image: getSmartImageProvider(product.imageUrl),
                                width: 100,
                                height: 100,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 100,
                                  height: 100,
                                  color: Colors.grey[200],
                                  child: const Icon(Icons.fastfood, color: Colors.grey),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // تفاصيل المنتج
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.name,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    restaurantName,
                                    style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${product.price.toStringAsFixed(0)} ج.س',
                                    style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                            // زر إزالة من المفضلة (قلب أحمر)
                            IconButton(
                              icon: const Icon(Icons.favorite_rounded, color: AppTheme.secondaryColor),
                              onPressed: () => favoritesProvider.toggleFavorite(product.id),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
