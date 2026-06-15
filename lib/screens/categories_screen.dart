import 'package:flutter/material.dart';
import 'package:mahmoud_delivery/l10n/app_localizations.dart';
import 'package:mahmoud_delivery/screens/store_listing_screen.dart';
import 'package:mahmoud_delivery/screens/grocery_products_screen.dart';
import 'package:mahmoud_delivery/screens/pharmacy_products_screen.dart';
import 'package:mahmoud_delivery/screens/send_parcel_screen.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    // كل قسم يفتح شاشته الخاصة — ليس فقط قائمة المطاعم
    final List<Map<String, dynamic>> categories = [
      {
        'title': loc?.restaurants ?? 'مطاعم',
        'imageUrl': 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=400&h=400&fit=crop&q=80',
        'color': const Color(0xFFFF6B35),
        'icon': Icons.restaurant_rounded,
        'screen': const StoreListingScreen(),
      },
      {
        'title': loc?.groceries ?? 'بقالة',
        'imageUrl': 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=400&h=400&fit=crop&q=80',
        'color': const Color(0xFF11998E),
        'icon': Icons.local_grocery_store_rounded,
        'screen': const GroceryProductsScreen(),
      },
      {
        'title': loc?.pharmacy ?? 'صيدلية',
        'imageUrl': 'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?w=400&h=400&fit=crop&q=80',
        'color': const Color(0xFFE53935),
        'icon': Icons.local_pharmacy_rounded,
        'screen': const PharmacyProductsScreen(),
      },
      {
        'title': 'حلويات',
        'imageUrl': 'https://images.unsplash.com/photo-1551024601-bec78aea704b?w=400&h=400&fit=crop&q=80',
        'color': const Color(0xFFEC407A),
        'icon': Icons.cake_rounded,
        // يفتح قائمة المطاعم مع فلتر حلويات
        'screen': const StoreListingScreen(filterCategory: 'حلويات'),
      },
      {
        'title': 'مشروبات',
        'imageUrl': 'https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=400&h=400&fit=crop&q=80',
        'color': const Color(0xFF1E88E5),
        'icon': Icons.local_drink_rounded,
        'screen': const StoreListingScreen(filterCategory: 'مشروبات'),
      },
      {
        'title': 'مشويات',
        'imageUrl': 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=400&h=400&fit=crop&q=80',
        'color': const Color(0xFFBF360C),
        'icon': Icons.outdoor_grill_rounded,
        'screen': const StoreListingScreen(filterCategory: 'مشويات'),
      },
      {
        'title': loc?.vegetables ?? 'خضروات',
        'imageUrl': 'https://images.unsplash.com/photo-1566385101042-1a0aa0c1268c?w=400&h=400&fit=crop&q=80',
        'color': const Color(0xFF43A047),
        'icon': Icons.eco_rounded,
        'screen': const GroceryProductsScreen(),
      },
      {
        'title': loc?.bakery ?? 'مخبوزات',
        'imageUrl': 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=400&h=400&fit=crop&q=80',
        'color': const Color(0xFFF9A825),
        'icon': Icons.bakery_dining_rounded,
        'screen': const StoreListingScreen(filterCategory: 'مخبوزات'),
      },
      {
        'title': loc?.parcels ?? 'توصيل طرود',
        'imageUrl': 'https://images.unsplash.com/photo-1586864387967-d02ef85d93e8?w=400&h=400&fit=crop&q=80',
        'color': const Color(0xFF7B1FA2),
        'icon': Icons.inventory_2_rounded,
        'screen': const SendParcelScreen(),
      },
    ];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).cardColor,
        elevation: 0,
        title: Text(loc?.categories ?? 'التصنيفات',
            style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold)),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 0.9,
        ),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final color = cat['color'] as Color;
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => cat['screen'] as Widget),
            ),
            child: Hero(
              tag: 'category_$index',
              child: Material(
                color: Colors.transparent,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(color: color.withValues(alpha: 0.25), blurRadius: 12, offset: const Offset(0, 6)),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Background image
                        Image.network(
                          cat['imageUrl'] as String,
                          fit: BoxFit.cover,
                          loadingBuilder: (_, child, prog) => prog == null ? child
                              : Container(color: color.withValues(alpha: 0.15),
                                  child: Center(child: CircularProgressIndicator(color: color, strokeWidth: 2))),
                          errorBuilder: (_, __, ___) => Container(color: color.withValues(alpha: 0.15),
                              child: Icon(cat['icon'] as IconData, color: color, size: 48)),
                        ),
                        // Gradient overlay
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, color.withValues(alpha: 0.85)],
                              stops: const [0.35, 1.0],
                            ),
                          ),
                        ),
                        // Icon + label
                        Positioned(
                          bottom: 0, left: 0, right: 0,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
                                  child: Icon(cat['icon'] as IconData, color: Colors.white, size: 22),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  cat['title'] as String,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white, shadows: [Shadow(blurRadius: 4)]),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
