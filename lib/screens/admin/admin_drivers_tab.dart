import 'package:flutter/material.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/screens/route_optimization_screen.dart';

class AdminDriversTab extends StatefulWidget {
  final DatabaseHelper dbHelper;
  const AdminDriversTab({super.key, required this.dbHelper});
  @override
  State<AdminDriversTab> createState() => _AdminDriversTabState();
}

class _AdminDriversTabState extends State<AdminDriversTab> with SingleTickerProviderStateMixin {
  List<DriverPerformance> _drivers = [];
  bool _isLoading = true;
  late AnimationController _animCtrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    _anim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic);
    _loadData();
  }

  @override
  void dispose() { _animCtrl.dispose(); super.dispose(); }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final d = await widget.dbHelper.getDriverPerformances();
    if (mounted) { setState(() { _drivers = d; _isLoading = false; }); _animCtrl.forward(from: 0); }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor));
    final totalDeliveries = _drivers.fold<int>(0, (s, d) => s + d.completedOrders);
    final avgRating = _drivers.isEmpty ? 0.0 : _drivers.fold<double>(0, (s, d) => s + d.customerRating) / _drivers.length;
    final bestDriver = _drivers.isNotEmpty ? _drivers.first : null;
    final goldCount = _drivers.where((d) => d.rewardTier == RewardTier.gold).length;
    final warningCount = _drivers.where((d) => d.rewardTier == RewardTier.warning).length;

    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
        physics: const BouncingScrollPhysics(),
        children: [
          _sectionHeader('🏅 نظام تقييم أداء السائقين'),
          const SizedBox(height: 6),
          Text('تقييم شامل مع مكافآت تلقائية بناءً على الأداء', style: TextStyle(color: Colors.grey[500], fontSize: 12)),
          const SizedBox(height: 16),
          // Summary
          Row(children: [
            _miniKpi(Icons.delivery_dining, '$totalDeliveries', 'توصيلات', AppTheme.primaryColor),
            const SizedBox(width: 8),
            _miniKpi(Icons.star_rounded, avgRating.toStringAsFixed(1), 'متوسط التقييم', AppTheme.warningColor),
            const SizedBox(width: 8),
            _miniKpi(Icons.emoji_events, '$goldCount', 'سائق ذهبي', const Color(0xFFFFD700)),
            const SizedBox(width: 8),
            _miniKpi(Icons.warning_rounded, '$warningCount', 'تحذير', AppTheme.dangerColor),
          ]),
          const SizedBox(height: 12),
          // Route Optimization Banner
          InkWell(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RouteOptimizationScreen())),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF1A237E), Color(0xFF3949AB)]),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(children: [
                Icon(Icons.alt_route_rounded, color: Colors.white, size: 28),
                SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('تحسين مسارات التوصيل 🗺️', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                  Text('خوارزمية TSP لأقصر مسار بين الطلبات', style: TextStyle(color: Colors.white70, fontSize: 11)),
                ])),
                Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          // Best driver highlight
          if (bestDriver != null) _bestDriverCard(bestDriver),
          const SizedBox(height: 20),
          _sectionHeader('📋 جميع السائقين'),
          const SizedBox(height: 12),
          // Reward legend
          _rewardLegend(),
          const SizedBox(height: 12),
          ..._drivers.map((d) => _driverCard(d)),
        ],
      ),
    );
  }

  Widget _bestDriverCard(DriverPerformance d) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFFA726)]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: const Color(0xFFFFD700).withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Row(children: [
        Container(
          width: 56, height: 56,
          decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(16)),
          child: const Center(child: Text('🥇', style: TextStyle(fontSize: 28))),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('⭐ أفضل سائق هذا الشهر', style: TextStyle(color: Colors.white70, fontSize: 11)),
          Text(d.driverName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          Row(children: [
            Text('${d.performanceScore.toStringAsFixed(1)} نقطة', style: const TextStyle(color: Colors.white, fontSize: 12)),
            const SizedBox(width: 12),
            Text('${d.completedOrders} توصيلة', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
        ])),
        Column(children: [
          const Text('المكافأة', style: TextStyle(color: Colors.white70, fontSize: 10)),
          Text('${d.rewardAmount.toStringAsFixed(0)} ج.س', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        ]),
      ]),
    );
  }

  Widget _driverCard(DriverPerformance d) {
    final tierInfo = _getTierInfo(d.rewardTier);
    final scoreColor = d.performanceScore >= 90 ? AppTheme.successColor
        : d.performanceScore >= 75 ? AppTheme.primaryColor
        : d.performanceScore >= 60 ? AppTheme.warningColor : AppTheme.dangerColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: d.rewardTier == RewardTier.warning
            ? AppTheme.dangerColor.withValues(alpha: 0.4) : Theme.of(context).dividerColor),
      ),
      child: InkWell(
        onTap: () => _showDriverDetails(d),
        borderRadius: BorderRadius.circular(14),
        child: Column(children: [
          Row(children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: (tierInfo['color'] as Color).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(child: Text(tierInfo['emoji'] as String, style: const TextStyle(fontSize: 22))),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(d.driverName, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: (tierInfo['color'] as Color).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(tierInfo['label'] as String, style: TextStyle(color: tierInfo['color'] as Color, fontSize: 9, fontWeight: FontWeight.bold)),
                ),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                _statChip(Icons.timer_outlined, '${d.avgDeliveryMinutes.toStringAsFixed(0)} د'),
                const SizedBox(width: 10),
                _statChip(Icons.star_outline_rounded, d.customerRating.toStringAsFixed(1)),
                const SizedBox(width: 10),
                _statChip(Icons.check_circle_outline, '${d.completedOrders}'),
              ]),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(d.performanceScore.toStringAsFixed(1), style: TextStyle(color: scoreColor, fontSize: 20, fontWeight: FontWeight.bold)),
              Text('نقطة', style: TextStyle(color: Colors.grey[500], fontSize: 10)),
            ]),
          ]),
          const SizedBox(height: 10),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (d.performanceScore / 100) * _anim.value,
              minHeight: 6,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation(scoreColor),
            ),
          ),
          if (d.rewardTier == RewardTier.warning) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.dangerColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(children: [
                Icon(Icons.warning_amber_rounded, color: AppTheme.dangerColor, size: 14),
                SizedBox(width: 6),
                Text('يحتاج تدريب إضافي — أداء منخفض', style: TextStyle(color: AppTheme.dangerColor, fontSize: 11)),
              ]),
            ),
          ],
          if (d.rewardAmount > 0) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.successColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(children: [
                const Icon(Icons.card_giftcard_rounded, color: AppTheme.successColor, size: 14),
                const SizedBox(width: 6),
                Text('مكافأة: ${d.rewardAmount.toStringAsFixed(0)} ج.س', style: const TextStyle(color: AppTheme.successColor, fontSize: 11, fontWeight: FontWeight.bold)),
              ]),
            ),
          ],
        ]),
      ),
    );
  }

  void _showDriverDetails(DriverPerformance d) {
    final tierInfo = _getTierInfo(d.rewardTier);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[400], borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Text(tierInfo['emoji'] as String, style: const TextStyle(fontSize: 40)),
          const SizedBox(height: 8),
          Text(d.driverName, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 20, fontWeight: FontWeight.bold)),
          Text(tierInfo['label'] as String, style: TextStyle(color: tierInfo['color'] as Color, fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 20),
          _detailRow('⏱️ متوسط التوصيل', '${d.avgDeliveryMinutes.toStringAsFixed(1)} دقيقة'),
          _detailRow('⭐ تقييم العملاء', '${d.customerRating.toStringAsFixed(1)} / 5.0'),
          _detailRow('📦 الطلبات المنجزة', '${d.completedOrders} طلب'),
          _detailRow('❌ الطلبات الملغاة', '${d.totalCancelledOrders} طلب'),
          _detailRow('⏰ نسبة الالتزام بالوقت', '${d.onTimePercentage.toStringAsFixed(1)}%'),
          _detailRow('📊 نقاط الأداء', '${d.performanceScore.toStringAsFixed(1)} / 100'),
          _detailRow('🎁 المكافأة', '${d.rewardAmount.toStringAsFixed(0)} ج.س'),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('إغلاق', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 10),
        ]),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 13)),
        Text(value, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 13)),
      ]),
    );
  }

  Widget _rewardLegend() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _tierBadge('🥇', 'ذهبي 90+', const Color(0xFFFFD700)),
        _tierBadge('🥈', 'فضي 75+', const Color(0xFFC0C0C0)),
        _tierBadge('🥉', 'برونزي 60+', const Color(0xFFCD7F32)),
        _tierBadge('⚠️', 'تحذير <60', AppTheme.dangerColor),
      ]),
    );
  }

  Widget _tierBadge(String emoji, String label, Color color) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(emoji, style: const TextStyle(fontSize: 20)),
      const SizedBox(height: 2),
      Text(label, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
    ]);
  }

  Widget _statChip(IconData icon, String value) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 12, color: Colors.grey[500]),
      const SizedBox(width: 3),
      Text(value, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
    ]);
  }

  Widget _miniKpi(IconData icon, String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.bold)),
          Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 9), textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  Map<String, dynamic> _getTierInfo(RewardTier tier) {
    switch (tier) {
      case RewardTier.gold: return {'emoji': '🥇', 'label': 'ذهبي', 'color': const Color(0xFFFFD700)};
      case RewardTier.silver: return {'emoji': '🥈', 'label': 'فضي', 'color': const Color(0xFFC0C0C0)};
      case RewardTier.bronze: return {'emoji': '🥉', 'label': 'برونزي', 'color': const Color(0xFFCD7F32)};
      case RewardTier.warning: return {'emoji': '⚠️', 'label': 'تحذير', 'color': AppTheme.dangerColor};
      default: return {'emoji': '👤', 'label': 'بدون', 'color': Colors.grey};
    }
  }

  Widget _sectionHeader(String title) {
    return Row(children: [
      Container(width: 4, height: 20, decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 10),
      Text(title, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 16, fontWeight: FontWeight.bold)),
    ]);
  }
}
