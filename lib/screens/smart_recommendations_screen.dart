import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/services/ai_service.dart';
import 'package:mahmoud_delivery/services/cart_provider.dart';
import 'package:provider/provider.dart';

/// ════════════════════════════════════════════════════
///  شاشة التوصيات الذكية — Smart Recommendations
/// ════════════════════════════════════════════════════
class SmartRecommendationsScreen extends StatefulWidget {
  final String userId;
  const SmartRecommendationsScreen({super.key, required this.userId});
  @override
  State<SmartRecommendationsScreen> createState() => _SmartRecommendationsScreenState();
}

class _SmartRecommendationsScreenState extends State<SmartRecommendationsScreen>
    with SingleTickerProviderStateMixin {
  final AIService _ai = AIService();
  List<Product> _products = [];
  bool _isLoading = true;
  late AnimationController _animCtrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _anim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic);
    _load();
  }

  @override
  void dispose() { _animCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    final products = await _ai.getSmartRecommendations(widget.userId, limit: 8);
    if (mounted) {
      setState(() { _products = products; _isLoading = false; });
      _animCtrl.forward(from: 0);
    }
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h >= 5 && h < 12) return 'صباح الخير! ☀️ جاهز لفطورك؟';
    if (h >= 12 && h < 17) return 'وقت الغداء 🍽️ ماذا تشتهي؟';
    if (h >= 17 && h < 21) return 'أوقات المساء الجميلة 🌆';
    return 'وجبة ليلية خفيفة 🌙';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).cardColor,
        elevation: 0,
        title: Row(children: [
          Container(padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20)),
          const SizedBox(width: 10),
          Text('توصيات ذكية لك', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 16)),
        ]),
      ),
      body: _isLoading
          ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              CircularProgressIndicator(color: AppTheme.primaryColor),
              SizedBox(height: 16),
              Text('الذكاء الاصطناعي يحلل تفضيلاتك...', style: TextStyle(color: Colors.grey)),
            ]))
          : AnimatedBuilder(
              animation: _anim,
              builder: (_, __) => ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                physics: const BouncingScrollPhysics(),
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(16)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_greeting, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      const Text('بناءً على سجل طلباتك والوقت الحالي', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  Row(children: [
                    Container(width: 4, height: 20, decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(2))),
                    const SizedBox(width: 10),
                    Text('مقترح لك الآن', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 16, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.auto_awesome, size: 12, color: AppTheme.primaryColor),
                        SizedBox(width: 4),
                        Text('AI', style: TextStyle(color: AppTheme.primaryColor, fontSize: 11, fontWeight: FontWeight.bold)),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  if (_products.isEmpty)
                    const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('لا توجد توصيات حالياً. أضف بعض المنتجات للمطاعم!', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey))))
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.75),
                      itemCount: _products.length,
                      itemBuilder: (ctx, i) {
                        final p = _products[i];
                        final reason = _ai.getRecommendationReason(p);
                        return FadeTransition(
                          opacity: _anim,
                          child: SlideTransition(
                            position: Tween<Offset>(begin: Offset(0, 0.3 * (1 - i / _products.length)), end: Offset.zero).animate(_anim),
                            child: _ProductCard(product: p, reason: reason),
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 20),
                  // How it works
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.15)),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Row(children: [Icon(Icons.psychology_rounded, size: 18, color: AppTheme.primaryColor), SizedBox(width: 6), Text('كيف يعمل الذكاء الاصطناعي؟', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 13))]),
                      const SizedBox(height: 10),
                      ...[
                        ('🕐', 'يحلل الوقت الحالي ويقترح وجبات مناسبة'),
                        ('📦', 'يتعلم من طلباتك السابقة'),
                        ('💰', 'يفضل المنتجات بالنطاق السعري الأنسب'),
                        ('🔍', 'يضيف منتجات جديدة للاستكشاف'),
                      ].map((e) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(children: [Text(e.$1, style: const TextStyle(fontSize: 14)), const SizedBox(width: 8), Expanded(child: Text(e.$2, style: TextStyle(color: Colors.grey[500], fontSize: 11)))]),
                      )),
                    ]),
                  ),
                ],
              ),
            ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  final String reason;
  const _ProductCard({required this.product, required this.reason});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16), border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          child: Stack(children: [
            Container(height: 110, width: double.infinity,
              color: AppTheme.primaryColor.withValues(alpha: 0.08),
              child: product.imageUrl.isNotEmpty
                ? Image.network(product.imageUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.restaurant, size: 40, color: AppTheme.primaryColor))
                : const Icon(Icons.restaurant, size: 40, color: AppTheme.primaryColor)),
            Positioned(top: 8, right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(8)),
                child: Text('${product.price.toStringAsFixed(0)} ج.س', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)))),
          ]),
        ),
        Expanded(child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(product.name, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(reason, style: const TextStyle(color: AppTheme.primaryColor, fontSize: 9), maxLines: 1, overflow: TextOverflow.ellipsis),
            const Spacer(),
            SizedBox(width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Provider.of<CartProvider>(context, listen: false).addItem(product.id, product.name, product.price, product.restaurantId, product.imageUrl);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت الإضافة للسلة ✅'), backgroundColor: AppTheme.successColor, duration: Duration(seconds: 1)));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  textStyle: const TextStyle(fontSize: 11),
                ),
                child: const Text('أضف للسلة'),
              ),
            ),
          ]),
        )),
      ]),
    );
  }
}

/// ════════════════════════════════════════════════════
///  عنصر عرض توقع وقت التوصيل — ETA Widget
/// ════════════════════════════════════════════════════
class ETAWidget extends StatelessWidget {
  final LatLng restaurantPos;
  final LatLng customerPos;
  final String restaurantCategory;
  final int itemCount;

  const ETAWidget({super.key, required this.restaurantPos, required this.customerPos, required this.restaurantCategory, this.itemCount = 1});

  @override
  Widget build(BuildContext context) {
    final eta = AIService().predictETA(restaurantPos: restaurantPos, customerPos: customerPos, restaurantCategory: restaurantCategory, itemCount: itemCount);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.schedule_rounded, color: Colors.white, size: 24)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('${eta.totalMinutes}', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(width: 4),
              Text('دقيقة', style: TextStyle(color: Colors.grey[500], fontSize: 14)),
              const SizedBox(width: 10),
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.auto_awesome, size: 10, color: AppTheme.primaryColor),
                  const SizedBox(width: 3),
                  Text('AI ${eta.confidence.toStringAsFixed(0)}%', style: const TextStyle(color: AppTheme.primaryColor, fontSize: 10, fontWeight: FontWeight.bold)),
                ])),
            ]),
            Text('وقت التوصيل المتوقع', style: TextStyle(color: Colors.grey[500], fontSize: 11)),
          ])),
          Text(eta.trafficStatus, style: const TextStyle(fontSize: 20)),
        ]),
        const SizedBox(height: 12),
        const Divider(height: 1),
        const SizedBox(height: 10),
        Text('تفصيل الوقت:', style: TextStyle(color: Colors.grey[500], fontSize: 11, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        ...eta.breakdown.entries.map((e) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(e.key, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
            Text(e.value, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 11)),
          ]),
        )),
        const SizedBox(height: 6),
        Row(children: [
          const Icon(Icons.location_on_outlined, size: 12, color: AppTheme.primaryColor),
          const SizedBox(width: 4),
          Text('المسافة: ${eta.distanceKm.toStringAsFixed(1)} كم', style: TextStyle(color: Colors.grey[500], fontSize: 10)),
        ]),
      ]),
    );
  }
}
