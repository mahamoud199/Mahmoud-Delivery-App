import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/utils/smart_image.dart';
import 'package:mahmoud_delivery/services/cart_provider.dart';

class PharmacyProductsScreen extends StatefulWidget {
  const PharmacyProductsScreen({super.key});
  @override
  State<PharmacyProductsScreen> createState() => _PharmacyProductsScreenState();
}

class _PharmacyProductsScreenState extends State<PharmacyProductsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'الكل';
  String _sortBy = 'الافتراضي';

  final List<Map<String, dynamic>> _allProducts = [
    {'name': 'أسبرين 500مج', 'price': 6.0, 'category': 'مسكنات', 'image': 'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?w=300&h=300&fit=crop&q=80', 'prescription': false},
    {'name': 'فيتامين C 1000مج', 'price': 18.0, 'category': 'فيتامينات', 'image': 'https://images.unsplash.com/photo-1556909114-f6e7ad7d3136?w=300&h=300&fit=crop&q=80', 'prescription': false},
    {'name': 'كريم مرطب للبشرة', 'price': 22.0, 'category': 'عناية بالبشرة', 'image': 'https://images.unsplash.com/photo-1556228578-0d85b1a4d571?w=300&h=300&fit=crop&q=80', 'prescription': false},
    {'name': 'معقم يدين 500مل', 'price': 10.0, 'category': 'تعقيم', 'image': 'https://images.unsplash.com/photo-1584483766114-2cea6facdf57?w=300&h=300&fit=crop&q=80', 'prescription': false},
    {'name': 'شاش طبي معقم', 'price': 14.0, 'category': 'إسعافات', 'image': 'https://images.unsplash.com/photo-1583324113626-70df0f4deaab?w=300&h=300&fit=crop&q=80', 'prescription': false},
    {'name': 'مرهم مضاد للالتهاب', 'price': 20.0, 'category': 'مراهم', 'image': 'https://images.unsplash.com/photo-1631549916768-4119b2e5f926?w=300&h=300&fit=crop&q=80', 'prescription': false},
    {'name': 'فيتامين D3', 'price': 25.0, 'category': 'فيتامينات', 'image': 'https://images.unsplash.com/photo-1550572017-edb797f398fb?w=300&h=300&fit=crop&q=80', 'prescription': false},
    {'name': 'شراب السعال للأطفال', 'price': 28.0, 'category': 'أدوية', 'image': 'https://images.unsplash.com/photo-1607619056574-7b8d3ee536b2?w=300&h=300&fit=crop&q=80', 'prescription': false},
    {'name': 'قطرات العين المرطبة', 'price': 18.0, 'category': 'عناية', 'image': 'https://images.unsplash.com/photo-1588773846628-17ecec701763?w=300&h=300&fit=crop&q=80', 'prescription': false},
    {'name': 'كريم واقي شمس SPF50', 'price': 38.0, 'category': 'عناية بالبشرة', 'image': 'https://images.unsplash.com/photo-1526366003456-b6a2e0ac9096?w=300&h=300&fit=crop&q=80', 'prescription': false},
    {'name': 'معجون أسنان بالفلورايد', 'price': 12.0, 'category': 'عناية بالفم', 'image': 'https://images.unsplash.com/photo-1559591937-0100f95b5402?w=300&h=300&fit=crop&q=80', 'prescription': false},
    {'name': 'ضغط الدم - أملوديبين', 'price': 35.0, 'category': 'أدوية', 'image': 'https://images.unsplash.com/photo-1471864190281-a93a3070b6de?w=300&h=300&fit=crop&q=80', 'prescription': true},
    {'name': 'فيتامين B Complex', 'price': 22.0, 'category': 'فيتامينات', 'image': 'https://images.unsplash.com/photo-1576092762791-dd9e2220afa1?w=300&h=300&fit=crop&q=80', 'prescription': false},
    {'name': 'لاصق طبي', 'price': 8.0, 'category': 'إسعافات', 'image': 'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?w=300&h=300&fit=crop&q=80', 'prescription': false},
    {'name': 'مزيل تعرق طبي', 'price': 16.0, 'category': 'عناية', 'image': 'https://images.unsplash.com/photo-1556228453-efd6c1ff04f6?w=300&h=300&fit=crop&q=80', 'prescription': false},
    {'name': 'ميزان حرارة رقمي', 'price': 45.0, 'category': 'أجهزة', 'image': 'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?w=300&h=300&fit=crop&q=80', 'prescription': false},
  ];

  final List<String> _categories = ['الكل', 'مسكنات', 'فيتامينات', 'أدوية', 'مراهم', 'عناية بالبشرة', 'عناية بالفم', 'إسعافات', 'تعقيم', 'عناية', 'أجهزة'];
  final List<String> _sortOptions = ['الافتراضي', 'السعر: الأقل أولاً', 'السعر: الأعلى أولاً', 'الاسم أبجدياً'];

  List<Map<String, dynamic>> get _filtered {
    List<Map<String, dynamic>> result = List.from(_allProducts);
    if (_selectedCategory != 'الكل') {
      result = result.where((p) => p['category'] == _selectedCategory).toList();
    }
    if (_searchQuery.isNotEmpty) {
      result = result.where((p) => (p['name'] as String).contains(_searchQuery) || (p['category'] as String).contains(_searchQuery)).toList();
    }
    switch (_sortBy) {
      case 'السعر: الأقل أولاً': result.sort((a, b) => (a['price'] as double).compareTo(b['price'] as double)); break;
      case 'السعر: الأعلى أولاً': result.sort((a, b) => (b['price'] as double).compareTo(a['price'] as double)); break;
      case 'الاسم أبجدياً': result.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String)); break;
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
        title: Text('الصيدلية', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold)),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded),
            onSelected: (v) => setState(() => _sortBy = v),
            itemBuilder: (_) => _sortOptions.map((s) => PopupMenuItem(value: s, child: Row(children: [
              if (_sortBy == s) const Icon(Icons.check, size: 16, color: AppTheme.primaryColor),
              if (_sortBy == s) const SizedBox(width: 8),
              Text(s),
            ]))).toList(),
          ),
        ],
      ),
      body: Column(children: [
        // Prescription notice
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.red.withValues(alpha: 0.2))),
          child: const Row(children: [
            Icon(Icons.info_outline_rounded, size: 14, color: Colors.red),
            SizedBox(width: 8),
            Expanded(child: Text('الأدوية المعلّمة 💊 تتطلب وصفة طبية. سيتحقق الصيدلاني عند التوصيل.', style: TextStyle(color: Colors.red, fontSize: 10))),
          ]),
        ),
        // Search
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'ابحث عن دواء أو منتج...',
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
                    color: sel ? Colors.red[400] : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: sel ? Colors.red[400]! : Theme.of(context).dividerColor),
                  ),
                  child: Text(c, style: TextStyle(color: sel ? Colors.white : Colors.grey[600], fontSize: 11, fontWeight: sel ? FontWeight.bold : FontWeight.normal)),
                ),
              );
            }).toList()),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(children: [
            Text('${items.length} منتج', style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
          ]),
        ),
        // Grid
        Expanded(
          child: items.isEmpty
              ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.medication_outlined, size: 60, color: Colors.grey.withValues(alpha: 0.4)),
                  const SizedBox(height: 12),
                  const Text('لا توجد منتجات', style: TextStyle(color: AppTheme.subTextColor)),
                  TextButton(onPressed: () => setState(() { _selectedCategory = 'الكل'; _searchCtrl.clear(); _searchQuery = ''; }), child: const Text('مسح الفلتر')),
                ]))
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  physics: const BouncingScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.70, crossAxisSpacing: 12, mainAxisSpacing: 12),
                  itemCount: items.length,
                  itemBuilder: (ctx, i) => _productCard(ctx, items[i]),
                ),
        ),
      ]),
    );
  }

  Widget _productCard(BuildContext context, Map<String, dynamic> p) {
    final isPrescription = p['prescription'] as bool;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: isPrescription ? Border.all(color: Colors.red.withValues(alpha: 0.3)) : null,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: AspectRatio(
              aspectRatio: 1,
              child: SmartImage(url: p['image'] as String, fit: BoxFit.cover),
            ),
          ),
          if (isPrescription) Positioned(top: 6, right: 6,
            child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(6)),
              child: const Text('💊 وصفة', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)))),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(6)),
            child: Text(p['category'] as String, style: const TextStyle(color: Colors.red, fontSize: 9, fontWeight: FontWeight.bold)),
          ),
        ),
        Expanded(child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(p['name'] as String, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 11), maxLines: 2, overflow: TextOverflow.ellipsis),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('${(p['price'] as double).toStringAsFixed(0)} ج.س', style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 13)),
              GestureDetector(
                onTap: () {
                  Provider.of<CartProvider>(context, listen: false).addItem(p['name'], p['name'], p['price'] as double, 'pharmacy', p['image']);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(isPrescription ? '💊 ${p['name']} — تذكر إحضار الوصفة!' : '✅ ${p['name']} أُضيف للسلة'),
                    backgroundColor: isPrescription ? Colors.orange : AppTheme.successColor,
                    duration: const Duration(seconds: 2), behavior: SnackBarBehavior.floating,
                  ));
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: Colors.red[400], borderRadius: BorderRadius.circular(8)),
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
