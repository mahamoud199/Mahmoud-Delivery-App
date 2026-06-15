import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/services/ai_service.dart';

/// شاشة تحسين مسارات التوصيل — Route Optimization
class RouteOptimizationScreen extends StatefulWidget {
  const RouteOptimizationScreen({super.key});
  @override
  State<RouteOptimizationScreen> createState() => _RouteOptimizationScreenState();
}

class _RouteOptimizationScreenState extends State<RouteOptimizationScreen>
    with SingleTickerProviderStateMixin {
  final AIService _ai = AIService();
  late AnimationController _animCtrl;
  late Animation<double> _anim;

  // موقع السائق — وسط الخرطوم
  final LatLng _driverPos = const LatLng(15.5527, 32.5324);

  // طلبات تجريبية واقعية في الخرطوم
  late List<DeliveryStop> _originalStops;
  RouteOptimizationResult? _result;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    _anim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic);
    _originalStops = [
      DeliveryStop(orderId: 'ORD-001', customerName: 'أحمد محمد', position: const LatLng(15.5880, 32.5346)),
      DeliveryStop(orderId: 'ORD-002', customerName: 'فاطمة علي', position: const LatLng(15.5010, 32.5600)),
      DeliveryStop(orderId: 'ORD-003', customerName: 'خالد عمر', position: const LatLng(15.5650, 32.5800)),
      DeliveryStop(orderId: 'ORD-004', customerName: 'سارة خالد', position: const LatLng(15.5200, 32.5100)),
      DeliveryStop(orderId: 'ORD-005', customerName: 'محمود حسن', position: const LatLng(15.5430, 32.5550)),
    ];
    _runOptimization();
  }

  @override
  void dispose() { _animCtrl.dispose(); super.dispose(); }

  void _runOptimization() {
    final res = _ai.optimizeRoute(driverPos: _driverPos, stops: _originalStops);
    setState(() { _result = res; });
    _animCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final res = _result;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).cardColor,
        elevation: 0,
        title: Row(children: [
          Container(padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.alt_route_rounded, color: Colors.white, size: 20)),
          const SizedBox(width: 10),
          Text('تحسين المسارات', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 16)),
        ]),
      ),
      body: res == null
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : AnimatedBuilder(
              animation: _anim,
              builder: (_, __) => ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                physics: const BouncingScrollPhysics(),
                children: [
                  // Savings Banner
                  if (res.savedDistanceKm > 0) Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(gradient: AppTheme.successGradient(), borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: AppTheme.successColor.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))]),
                    child: Row(children: [
                      const Text('🚀', style: TextStyle(fontSize: 32)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('تم تحسين المسار!', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        Text('وفّرت ${res.savedDistanceKm.toStringAsFixed(1)} كم و${res.savedTimeMinutes} دقيقة',
                            style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text('-${res.savedDistanceKm.toStringAsFixed(1)} كم', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                        Text('-${res.savedTimeMinutes} دقيقة', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  // Stats
                  Row(children: [
                    Expanded(child: _statCard('إجمالي المسافة', '${res.totalDistanceKm.toStringAsFixed(1)} كم', Icons.straighten_rounded, AppTheme.primaryColor)),
                    const SizedBox(width: 10),
                    Expanded(child: _statCard('وقت التوصيل', '${res.totalTimeMinutes} دقيقة', Icons.timer_outlined, AppTheme.warningColor)),
                    const SizedBox(width: 10),
                    Expanded(child: _statCard('عدد الطلبات', '${res.orderedStops.length} طلبات', Icons.shopping_bag_outlined, AppTheme.successColor)),
                  ]),
                  const SizedBox(height: 20),
                  // Map
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 300,
                      child: FlutterMap(
                        options: MapOptions(initialCenter: _driverPos, initialZoom: 12.5),
                        children: [
                          TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.mahmoud.delivery'),
                          PolylineLayer(polylines: [
                            Polyline(
                              points: [_driverPos, ...res.orderedStops.map((s) => s.position)],
                              strokeWidth: 3.5,
                              color: AppTheme.primaryColor,
                              isDotted: false,
                            ),
                          ]),
                          MarkerLayer(markers: [
                            // Driver
                            Marker(point: _driverPos, width: 44, height: 44,
                              child: Container(
                                decoration: BoxDecoration(color: AppTheme.primaryColor, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2),
                                  boxShadow: [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.4), blurRadius: 8)]),
                                child: const Icon(Icons.delivery_dining, color: Colors.white, size: 22))),
                            // Stops
                            ...res.orderedStops.asMap().entries.map((e) => Marker(
                              point: e.value.position, width: 40, height: 40,
                              child: Container(
                                decoration: BoxDecoration(color: AppTheme.warningColor, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                                child: Center(child: Text('${e.key + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)))),
                            )),
                          ]),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Ordered stops list
                  Row(children: [
                    Container(width: 4, height: 20, decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(2))),
                    const SizedBox(width: 10),
                    Text('ترتيب التوصيل المُحسَّن', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 16, fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 12),
                  ...res.orderedStops.asMap().entries.map((e) {
                    final idx = e.key;
                    final stop = e.value;
                    return AnimatedContainer(
                      duration: Duration(milliseconds: 300 + idx * 100),
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Theme.of(context).dividerColor),
                      ),
                      child: Row(children: [
                        Container(width: 36, height: 36,
                          decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(10)),
                          child: Center(child: Text('${idx + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)))),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(stop.customerName, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 14)),
                          Text(stop.orderId, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                        ])),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: AppTheme.successColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                          child: const Text('التالي', style: TextStyle(color: AppTheme.successColor, fontSize: 11, fontWeight: FontWeight.bold))),
                      ]),
                    );
                  }),
                  const SizedBox(height: 16),
                  // Algorithm info
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Row(children: [Icon(Icons.info_outline_rounded, size: 16, color: AppTheme.primaryColor), SizedBox(width: 6), Text('الخوارزمية المستخدمة', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 13))]),
                      const SizedBox(height: 6),
                      Text('Nearest Neighbor TSP (مشكلة البائع المتجول) — تحسب أقصر مسار بين ${_originalStops.length} نقاط توصيل بدقة عالية لتوفير الوقت والوقود.',
                          style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                    ]),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: 0.2))),
      child: Column(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 6),
        Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
        Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 9), textAlign: TextAlign.center),
      ]),
    );
  }
}
