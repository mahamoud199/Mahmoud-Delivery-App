import 'package:flutter/material.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/screens/store_detail_screen.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/utils/smart_image.dart';

class StoreListingScreen extends StatefulWidget {
  final String? filterCategory;
  const StoreListingScreen({super.key, this.filterCategory});

  @override
  State<StoreListingScreen> createState() => _StoreListingScreenState();
}

class _StoreListingScreenState extends State<StoreListingScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Restaurant> _all = [];
  List<Restaurant> _filtered = [];
  bool _isLoading = true;
  String _selectedFilter = 'الكل';
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  final List<String> _filters = ['الكل', 'الأعلى تقييماً', 'الأسرع توصيلاً', 'الأرخص توصيلاً'];

  @override
  void initState() {
    super.initState();
    _loadRestaurants();
  }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _loadRestaurants() async {
    final data = await _dbHelper.getRestaurants();
    if (mounted) {
      setState(() {
        _all = data;
        _applyFilters();
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    List<Restaurant> result = List.from(_all);

    // 1. Category filter (passed from categories screen)
    if (widget.filterCategory != null && widget.filterCategory!.isNotEmpty) {
      result = result.where((r) => r.category.contains(widget.filterCategory!)).toList();
    }

    // 2. Search filter
    if (_searchQuery.isNotEmpty) {
      result = result.where((r) =>
          r.name.contains(_searchQuery) ||
          r.category.contains(_searchQuery)).toList();
    }

    // 3. Sort filter
    switch (_selectedFilter) {
      case 'الأعلى تقييماً':
        result.sort((a, b) => (double.tryParse(b.rating) ?? 0).compareTo(double.tryParse(a.rating) ?? 0));
        break;
      case 'الأسرع توصيلاً':
        // Extract first number from delivery time like "20-30 دقيقة"
        result.sort((a, b) {
          final aMin = int.tryParse(a.deliveryTime.split('-').first.trim()) ?? 99;
          final bMin = int.tryParse(b.deliveryTime.split('-').first.trim()) ?? 99;
          return aMin.compareTo(bMin);
        });
        break;
      case 'الأرخص توصيلاً':
        result.sort((a, b) {
          final aFee = double.tryParse(a.deliveryFee.replaceAll(RegExp(r'[^\d.]'), '')) ?? 99;
          final bFee = double.tryParse(b.deliveryFee.replaceAll(RegExp(r'[^\d.]'), '')) ?? 99;
          return aFee.compareTo(bFee);
        });
        break;
    }

    setState(() => _filtered = result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).cardColor,
        elevation: 0,
        title: Text(widget.filterCategory ?? 'المطاعم',
            style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold)),
        actions: [
          if (_filtered.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Center(child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                child: Text('${_filtered.length} مطعم', style: const TextStyle(color: AppTheme.primaryColor, fontSize: 12, fontWeight: FontWeight.bold)),
              )),
            ),
        ],
      ),
      body: Column(children: [
        // Search Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) { _searchQuery = v; _applyFilters(); },
            decoration: InputDecoration(
              hintText: 'ابحث عن مطعم أو صنف...',
              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _searchQuery.isNotEmpty ? IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () { _searchCtrl.clear(); _searchQuery = ''; _applyFilters(); },
              ) : null,
              filled: true,
              fillColor: Theme.of(context).cardColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ),
        // Filter Chips — فلترة فعلية
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: _filters.map((f) {
              final isSelected = f == _selectedFilter;
              return GestureDetector(
                onTap: () { setState(() => _selectedFilter = f); _applyFilters(); },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected ? AppTheme.primaryColor : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: isSelected ? AppTheme.primaryColor : Theme.of(context).dividerColor),
                    boxShadow: isSelected ? [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.25), blurRadius: 6, offset: const Offset(0, 2))] : [],
                  ),
                  child: Text(f, style: TextStyle(color: isSelected ? Colors.white : Colors.grey[600], fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, fontSize: 12)),
                ),
              );
            }).toList(),
          ),
        ),
        // Results
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
              : _filtered.isEmpty
                  ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.search_off_rounded, size: 60, color: Colors.grey.withValues(alpha: 0.4)),
                      const SizedBox(height: 12),
                      const Text('لا توجد نتائج', style: TextStyle(color: AppTheme.subTextColor, fontSize: 16)),
                      if (_searchQuery.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        TextButton(onPressed: () { _searchCtrl.clear(); _searchQuery = ''; _selectedFilter = 'الكل'; _applyFilters(); },
                            child: const Text('مسح الفلتر')),
                      ],
                    ]))
                  : RefreshIndicator(
                      onRefresh: _loadRestaurants,
                      color: AppTheme.primaryColor,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                        itemCount: _filtered.length,
                        itemBuilder: (ctx, i) => _buildStoreCard(ctx, _filtered[i]),
                      ),
                    ),
        ),
      ]),
    );
  }

  Widget _buildStoreCard(BuildContext context, Restaurant res) {
    final rating = double.tryParse(res.rating) ?? 0;
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StoreDetailScreen(restaurant: res))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Restaurant image — full width, correct aspect ratio
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: AspectRatio(
              aspectRatio: 16 / 7,
              child: SmartImage(url: res.imageUrl, fit: BoxFit.cover),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(res.name, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 16, fontWeight: FontWeight.bold))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.amber.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
                    const SizedBox(width: 3),
                    Text(res.rating, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.amber)),
                  ]),
                ),
              ]),
              const SizedBox(height: 4),
              Text(res.category, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
              const SizedBox(height: 10),
              Row(children: [
                _infoChip(Icons.access_time_rounded, res.deliveryTime),
                const SizedBox(width: 12),
                _infoChip(Icons.delivery_dining_rounded, 'توصيل: ${res.deliveryFee}'),
                const Spacer(),
                // Rating visual bar
                SizedBox(width: 60, child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: rating / 5,
                    minHeight: 4,
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation(rating >= 4.5 ? AppTheme.successColor : rating >= 4.0 ? Colors.amber : AppTheme.warningColor),
                  ),
                )),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 13, color: Colors.grey[500]),
      const SizedBox(width: 3),
      Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
    ]);
  }
}
