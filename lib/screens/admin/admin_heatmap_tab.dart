import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';

/// ══════════════════════════════════════════════════════════════
///  تبويب الخريطة الحرارية — User Behavior Heatmap
/// ══════════════════════════════════════════════════════════════
class AdminHeatmapTab extends StatefulWidget {
  final DatabaseHelper dbHelper;
  const AdminHeatmapTab({super.key, required this.dbHelper});

  @override
  State<AdminHeatmapTab> createState() => _AdminHeatmapTabState();
}

class _AdminHeatmapTabState extends State<AdminHeatmapTab>
    with SingleTickerProviderStateMixin {
  List<OrderLocation> _locations = [];
  bool _isLoading = true;
  late AnimationController _animController;
  late Animation<double> _animValue;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _animValue = CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic);
    _loadData();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final locs = await widget.dbHelper.getOrderLocations();
    if (mounted) {
      setState(() {
        _locations = locs;
        _isLoading = false;
      });
      _animController.forward(from: 0);
    }
  }

  Color _getHeatColor(int orderCount, int maxOrders) {
    final ratio = orderCount / (maxOrders == 0 ? 1 : maxOrders);
    if (ratio > 0.75) return const Color(0xFFFF1744); // Red hot
    if (ratio > 0.50) return const Color(0xFFFF9100); // Orange
    if (ratio > 0.25) return const Color(0xFFFFEA00); // Yellow
    return const Color(0xFF69F0AE); // Green cool
  }

  double _getRadius(int orderCount, int maxOrders) {
    final ratio = orderCount / (maxOrders == 0 ? 1 : maxOrders);
    return 30.0 + ratio * 50.0; // 30–80 px
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryColor),
      );
    }

    final maxOrders = _locations.isNotEmpty
        ? _locations.map((l) => l.orderCount).reduce((a, b) => a > b ? a : b)
        : 1;
    final totalOrders = _locations.fold<int>(0, (s, l) => s + l.orderCount);
    final totalRevenue = _locations.fold<double>(0, (s, l) => s + l.totalRevenue);
    final top5 = _locations.take(5).toList();

    return AnimatedBuilder(
      animation: _animValue,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
          physics: const BouncingScrollPhysics(),
          children: [
            _sectionHeader(context, '🗺️ خريطة حرارية لسلوك المستخدمين'),
            const SizedBox(height: 6),
            Text('عرض كثافة الطلبات جغرافياً لتوجيه السائقين بذكاء',
                style: TextStyle(color: Colors.grey[500], fontSize: 12)),
            const SizedBox(height: 16),

            // Summary KPIs
            Row(children: [
              _miniKpi(Icons.location_on_rounded, '$totalOrders', 'إجمالي الطلبات',
                  AppTheme.primaryColor),
              const SizedBox(width: 10),
              _miniKpi(Icons.monetization_on_rounded,
                  '${(totalRevenue / 1000).toStringAsFixed(1)}K',
                  'الإيرادات (ألف ج.س)', AppTheme.successColor),
              const SizedBox(width: 10),
              _miniKpi(Icons.pin_drop_rounded, '${_locations.length}',
                  'مناطق نشطة', AppTheme.warningColor),
            ]),
            const SizedBox(height: 16),

            // Map
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 350,
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).dividerColor),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: FlutterMap(
                  options: const MapOptions(
                    initialCenter: LatLng(15.5880, 32.5346),
                    initialZoom: 12.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.mahmoud.delivery',
                    ),
                    // Heatmap circles
                    CircleLayer(
                      circles: _locations.map((loc) {
                        final color = _getHeatColor(loc.orderCount, maxOrders);
                        final radius = _getRadius(loc.orderCount, maxOrders) * _animValue.value;
                        return CircleMarker(
                          point: LatLng(loc.latitude, loc.longitude),
                          radius: radius,
                          color: color.withValues(alpha: 0.35),
                          borderColor: color.withValues(alpha: 0.7),
                          borderStrokeWidth: 2,
                        );
                      }).toList(),
                    ),
                    // Labels
                    MarkerLayer(
                      markers: _locations.where((l) => l.orderCount > 100).map((loc) {
                        return Marker(
                          point: LatLng(loc.latitude, loc.longitude),
                          width: 90,
                          height: 36,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.black87,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(loc.areaName,
                                    style: const TextStyle(color: Colors.white, fontSize: 8,
                                        fontWeight: FontWeight.bold),
                                    overflow: TextOverflow.ellipsis),
                                Text('${loc.orderCount} طلب',
                                    style: const TextStyle(color: Colors.amber, fontSize: 7)),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Legend
            _glassCard(child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _heatLegend(const Color(0xFFFF1744), 'ذروة عالية'),
                _heatLegend(const Color(0xFFFF9100), 'ذروة متوسطة'),
                _heatLegend(const Color(0xFFFFEA00), 'نشاط معتدل'),
                _heatLegend(const Color(0xFF69F0AE), 'نشاط منخفض'),
              ],
            )),
            const SizedBox(height: 20),

            // Top 5 Areas
            _sectionHeader(context, '🏆 أكثر المناطق طلباً'),
            const SizedBox(height: 12),
            ...top5.asMap().entries.map((entry) {
              final idx = entry.key;
              final loc = entry.value;
              final pct = (loc.orderCount / totalOrders * 100);
              return _areaCard(idx + 1, loc, pct);
            }),
            const SizedBox(height: 20),

            // Driver Routing Suggestions
            _sectionHeader(context, '🚴 توصيات توجيه السائقين'),
            const SizedBox(height: 12),
            _routingCard(
              icon: Icons.local_shipping_rounded,
              color: const Color(0xFFFF1744),
              title: 'مناطق ذروة — أولوية قصوى',
              areas: _locations.where((l) => l.orderCount > (maxOrders * 0.75)).map((l) => l.areaName).toList(),
              recommendation: 'ننصح بتوجيه 3-4 سائقين إلى هذه المناطق خلال ساعات الذروة',
            ),
            const SizedBox(height: 8),
            _routingCard(
              icon: Icons.speed_rounded,
              color: const Color(0xFFFF9100),
              title: 'مناطق نشطة — تغطية عادية',
              areas: _locations
                  .where((l) => l.orderCount > (maxOrders * 0.25) && l.orderCount <= (maxOrders * 0.75))
                  .map((l) => l.areaName).toList(),
              recommendation: 'سائق أو اثنان يكفيان لتغطية هذه المناطق',
            ),
            const SizedBox(height: 8),
            _routingCard(
              icon: Icons.explore_rounded,
              color: const Color(0xFF69F0AE),
              title: 'مناطق هادئة — تغطية حسب الطلب',
              areas: _locations
                  .where((l) => l.orderCount <= (maxOrders * 0.25))
                  .map((l) => l.areaName).toList(),
              recommendation: 'يمكن تغطيتها بسائق واحد أو عند الطلب فقط',
            ),
          ],
        );
      },
    );
  }

  Widget _miniKpi(IconData icon, String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(
              color: color, fontSize: 18, fontWeight: FontWeight.bold)),
          Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 10),
              textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  Widget _heatLegend(Color color, String label) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 16, height: 16,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.5),
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 2),
        ),
      ),
      const SizedBox(height: 4),
      Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 9)),
    ]);
  }

  Widget _areaCard(int rank, OrderLocation loc, double pct) {
    final medalColors = [
      const Color(0xFFFFD700),
      const Color(0xFFC0C0C0),
      const Color(0xFFCD7F32),
      Colors.grey,
      Colors.grey,
    ];
    final color = rank <= 3 ? medalColors[rank - 1] : Colors.grey;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text('#$rank', style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 14)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(loc.areaName, style: TextStyle(
                color: Theme.of(context).textTheme.bodyLarge!.color!,
                fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 4),
            Row(children: [
              Icon(Icons.shopping_bag_outlined, size: 12, color: Colors.grey[500]),
              const SizedBox(width: 4),
              Text('${loc.orderCount} طلب', style: TextStyle(color: Colors.grey[500], fontSize: 11)),
              const SizedBox(width: 12),
              Icon(Icons.monetization_on_outlined, size: 12, color: Colors.grey[500]),
              const SizedBox(width: 4),
              Text('${loc.totalRevenue.toStringAsFixed(0)} ج.س',
                  style: TextStyle(color: Colors.grey[500], fontSize: 11)),
            ]),
          ],
        )),
        // Percentage bar
        SizedBox(
          width: 60,
          child: Column(children: [
            Text('${pct.toStringAsFixed(1)}%', style: const TextStyle(
                color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct / 100 * _animValue.value,
                minHeight: 5,
                backgroundColor: Colors.grey[300],
                valueColor: AlwaysStoppedAnimation(
                  _getHeatColor(loc.orderCount,
                      _locations.isNotEmpty ? _locations.first.orderCount : 1)),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _routingCard({
    required IconData icon,
    required Color color,
    required String title,
    required List<String> areas,
    required String recommendation,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(title, style: TextStyle(
              color: Theme.of(context).textTheme.bodyLarge!.color!,
              fontWeight: FontWeight.bold, fontSize: 13))),
        ]),
        if (areas.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: areas.map((a) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(a, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
            )).toList(),
          ),
        ],
        const SizedBox(height: 8),
        Text(recommendation, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
      ]),
    );
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: child,
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Row(children: [
      Container(
        width: 4, height: 20,
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient(),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 10),
      Text(title, style: TextStyle(
          color: Theme.of(context).textTheme.bodyLarge!.color!,
          fontSize: 16, fontWeight: FontWeight.bold)),
    ]);
  }
}
