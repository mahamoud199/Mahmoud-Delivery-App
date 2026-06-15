import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/utils/smart_image.dart';
import 'package:mahmoud_delivery/services/cart_provider.dart';

class GroceryProductsScreen extends StatefulWidget {
  const GroceryProductsScreen({super.key});
  @override
  State<GroceryProductsScreen> createState() => _GroceryProductsScreenState();
}

class _GroceryProductsScreenState extends State<GroceryProductsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'الكل';
  String _sortBy = 'الافتراضي';

  // بيانات حقيقية مع صور Unsplash بأحجام مناسبة (300x300)
  final List<Map<String, dynamic>> _allProducts = [
    {'name': 'أرز بسمتي 1كجم', 'price': 28.0, 'category': 'حبوب', 'image': 'https://images.unsplash.com/photo-1586201375761-83865001e31c?w=300&h=300&fit=crop&q=80', 'unit': 'كيس'},
    {'name': 'زيت نباتي 1لتر', 'price': 38.0, 'category': 'زيوت', 'image': 'https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?w=300&h=300&fit=crop&q=80', 'unit': 'لتر'},
    {'name': 'دقيق أبيض 2كجم', 'price': 18.0, 'category': 'حبوب', 'image': 'https://images.unsplash.com/photo-1574323347407-f5e1ad6d020b?w=300&h=300&fit=crop&q=80', 'unit': 'كيس'},
    {'name': 'سكر أبيض 1كجم', 'price': 14.0, 'category': 'مواد غذائية', 'image': 'https://images.unsplash.com/photo-1559825481-12a05cc00344?w=300&h=300&fit=crop&q=80', 'unit': 'كيس'},
    {'name': 'ملح طعام', 'price': 5.0, 'category': 'مواد غذائية', 'image': 'https://images.unsplash.com/photo-1556650891-36a43bcd4ca1?w=300&h=300&fit=crop&q=80', 'unit': 'عبوة'},
    {'name': 'شاي أحمر', 'price': 22.0, 'category': 'مشروبات', 'image': 'https://images.unsplash.com/photo-1594631252845-29fc4cc8cde9?w=300&h=300&fit=crop&q=80', 'unit': 'علبة'},
    {'name': 'قهوة عربية', 'price': 35.0, 'category': 'مشروبات', 'image': 'https://images.unsplash.com/photo-1447933601403-0c6688de566e?w=300&h=300&fit=crop&q=80', 'unit': 'علبة'},
    {'name': 'حليب طازج 1لتر', 'price': 9.0, 'category': 'ألبان', 'image': 'https://images.unsplash.com/photo-1550583724-b2692b85b150?w=300&h=300&fit=crop&q=80', 'unit': 'لتر'},
    {'name': 'بيض بلدي دزينة', 'price': 20.0, 'category': 'بروتينات', 'image': 'https://images.unsplash.com/photo-1587486913049-53fc88980cfc?w=300&h=300&fit=crop&q=80', 'unit': 'دزينة'},
    {'name': 'جبن أبيض 250جم', 'price': 25.0, 'category': 'ألبان', 'image': 'https://images.unsplash.com/photo-1486297678162-eb2a19b0a32d?w=300&h=300&fit=crop&q=80', 'unit': 'عبوة'},
    {'name': 'زبدة طبيعية', 'price': 30.0, 'category': 'ألبان', 'image': 'https://images.unsplash.com/photo-1589985270826-4b7bb135bc9d?w=300&h=300&fit=crop&q=80', 'unit': 'عبوة'},
    {'name': 'خبز عيش بلدي', 'price': 3.0, 'category': 'مخبوزات', 'image': 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=300&h=300&fit=crop&q=80', 'unit': 'ربطة'},
    {'name': 'طماطم طازجة 1كجم', 'price': 8.0, 'category': 'خضروات', 'image': 'https://images.unsplash.com/photo-1558818498-28c1e002b655?w=300&h=300&fit=crop&q=80', 'unit': 'كجم'},
    {'name': 'بصل أصفر 1كجم', 'price': 6.0, 'category': 'خضروات', 'image': 'https://images.unsplash.com/photo-1620574387735-3624d75b2dbc?w=300&h=300&fit=crop&q=80', 'unit': 'كجم'},
    {'name': 'موز طازج 1كجم', 'price': 12.0, 'category': 'فواكه', 'image': 'https://images.unsplash.com/photo-1528825871115-3581a5387919?w=300&h=300&fit=crop&q=80', 'unit': 'كجم'},
    {'name': 'تفاح أحمر 1كجم', 'price': 18.0, 'category': 'فواكه', 'image': 'https://images.unsplash.com/photo-1570913149827-d2ac84ab3f9a?w=300&h=300&fit=crop&q=80', 'unit': 'كجم'},
  ];

  final List<String> _categories = ['الكل', 'حبوب', 'زيوت', 'مواد غذائية', 'مشروبات', 'ألبان', 'بروتينات', 'مخبوزات', 'خضروات', 'فواكه'];
  final List<String> _sortOptions = ['الافتراضي', 'السعر: الأقل أولاً', 'السعر: الأعلى أولاً', 'الاسم أبجدياً'];

  List<Map<String, dynamic>> get _filtered {
    List<Map<String, dynamic>> result = List.from(_allProducts);

    // Filter by category
    if (_selectedCategory != 'الكل') {
      result = result.where((p) => p['category'] == _selectedCategory).toList();
    }

    // Filter by search
    if (_searchQuery.isNotEmpty) {
      result = result.where((p) => (p['name'] as String).contains(_searchQuery) || (p['category'] as String).contains(_searchQuery)).toList();
    }

    // Sort
    switch (_sortBy) {
      case 'السعر: الأقل أولاً':
        result.sort((a, b) => (a['price'] as double).compareTo(b['price'] as double));
        break;
      case 'السعر: الأعلى أولاً':
        result.sort((a, b) => (b['price'] as double).compareTo(a['price'] as double));
        break;
      case 'الاسم أبجدياً':
        result.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
        break;
    }
    return result;
  }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).cardColor,
        elevation: 0,
        title: Text('البقالة', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold)),
        actions: [
          // Sort button
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded),
            onSelected: (v) => setState(() => _sortBy = v),
            itemBuilder: (_) => _sortOptions.map((s) => PopupMenuItem(value: s, child: Row(children: [
              if (_sortBy == s) const Icon(Icons.check, size: 16, color: AppTheme.primaryColor),
              if (_sortBy == s) const SizedBox(width: 8),
              Text(s, style: TextStyle(fontWeight: _sortBy == s ? FontWeight.bold : FontWeight.normal)),
            ]))).toList(),
          ),
        ],
      ),
      body: Column(children: [
        // Search
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'ابحث عن منتج...',
              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _searchQuery.isNotEmpty ? IconButton(icon: const Icon(Icons.close_rounded, size: 18), onPressed: () => setState(() { _searchCtrl.clear(); _searchQuery = ''; })) : null,
              filled: true, fillColor: Theme.of(context).cardColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ),
        // Category chips
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12),
            children: _categories.map((c) {
              final sel = c == _selectedCategory;
              return GestureDetector(
                onTap: () => setState(() => _selectedCategory = c),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.only(right: 8, top: 4, bottom: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: sel ? AppTheme.primaryColor : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: sel ? AppTheme.primaryColor : Theme.of(context).dividerColor),
                  ),
                  child: Text(c, style: TextStyle(color: sel ? Colors.white : Colors.grey[600], fontSize: 11, fontWeight: sel ? FontWeight.bold : FontWeight.normal)),
                ),
              );
            }).toList()),
        ),
        // Count
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(children: [
            Text('${items.length} منتج', style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
            if (_sortBy != 'الافتراضي') ...[
              const SizedBox(width: 8),
              Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                child: Text('ترتيب: $_sortBy', style: const TextStyle(color: AppTheme.primaryColor, fontSize: 10))),
            ],
          ]),
        ),
        // Grid
        Expanded(
          child: items.isEmpty
              ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.search_off_rounded, size: 60, color: Colors.grey.withValues(alpha: 0.4)),
                  const SizedBox(height: 12),
                  const Text('لا توجد منتجات', style: TextStyle(color: AppTheme.subTextColor)),
                  TextButton(onPressed: () => setState(() { _selectedCategory = 'الكل'; _searchCtrl.clear(); _searchQuery = ''; }), child: const Text('مسح الفلتر')),
                ]))
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  physics: const BouncingScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.65, crossAxisSpacing: 12, mainAxisSpacing: 12),
                  itemCount: items.length,
                  itemBuilder: (ctx, i) => _productCard(ctx, items[i]),
                ),
        ),
      ]),
    );
  }

  Widget _productCard(BuildContext context, Map<String, dynamic> p) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Image — square crop, consistent size
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
          child: AspectRatio(
            aspectRatio: 1,
            child: SmartImage(url: p['image'] as String, fit: BoxFit.cover),
          ),
        ),
        // Category badge
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
            child: Text(p['category'] as String, style: const TextStyle(color: AppTheme.primaryColor, fontSize: 9, fontWeight: FontWeight.bold)),
          ),
        ),
        Expanded(child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(p['name'] as String, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('${(p['price'] as double).toStringAsFixed(0)} ج.س', style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 13)),
              GestureDetector(
                onTap: () {
                  Provider.of<CartProvider>(context, listen: false).addItem(p['name'], p['name'], p['price'] as double, 'grocery', p['image']);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ ${p['name']} أُضيف للسلة'), backgroundColor: AppTheme.successColor, duration: const Duration(seconds: 1), behavior: SnackBarBehavior.floating));
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.add, color: Colors.white, size: 16),
                ),
              ),
            ]),
          ]),
        )),
      ]),
    );
  }
}
