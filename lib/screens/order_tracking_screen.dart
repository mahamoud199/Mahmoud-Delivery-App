import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/screens/in_app_call_screen.dart';
import 'package:mahmoud_delivery/screens/smart_recommendations_screen.dart';
import 'package:mahmoud_delivery/services/weather_service.dart';
import 'package:mahmoud_delivery/services/routing_service.dart';
import 'dart:async';

class OrderTrackingScreen extends StatefulWidget {
  final String orderId;
  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen>
    with TickerProviderStateMixin {
  int _currentStep = 0;
  Timer? _timer;
  late MapController _mapController;
  late AnimationController _pulseController;

  // إحداثيات الخرطوم - السودان
  final LatLng _restaurantLocation = const LatLng(15.5007, 32.5599);
  final LatLng _customerLocation   = const LatLng(15.5527, 32.5324);

  late LatLng _driverLocation;
  List<LatLng> _routePoints = [];

  // ── APIs data ──
  WeatherData? _weather;
  RouteResult? _routeResult;
  bool _loadingRoute = true;
  bool _loadingWeather = true;

  // index along route for animated driver
  int _driverRouteIndex = 0;

  @override
  void initState() {
    super.initState();
    _mapController  = MapController();
    _driverLocation = _restaurantLocation;

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _fetchAll();

    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted) return;
      setState(() {
        if (_currentStep < 3) _currentStep++;
        if (_currentStep >= 2 && _routePoints.isNotEmpty) {
          // حرك السائق على المسار الحقيقي
          final maxIdx = _routePoints.length - 1;
          _driverRouteIndex = (_driverRouteIndex + 2).clamp(0, maxIdx);
          _driverLocation = _routePoints[_driverRouteIndex];
          if (_currentStep >= 3) {
            _driverLocation = _customerLocation;
            timer.cancel();
          }
        }
      });
    });
  }

  Future<void> _fetchAll() async {
    // جلب المسار الحقيقي من OSRM
    final route = await RoutingService.getRoute(
      origin: _restaurantLocation,
      destination: _customerLocation,
    );
    if (mounted) {
      setState(() {
        _routeResult = route;
        _routePoints = route?.points ?? [_restaurantLocation, _customerLocation];
        _loadingRoute = false;
      });
    }

    // جلب الطقس لموقع الخرطوم
    final weather = await WeatherService.getWeather(
      latitude:  _customerLocation.latitude,
      longitude: _customerLocation.longitude,
    );
    if (mounted) {
      setState(() {
        _weather = weather;
        _loadingWeather = false;
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _startSecureCall() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const InAppCallScreen(
            targetName: 'محمد عمر (المندوب)', role: 'driver'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final steps = [
      {'title': 'تم تأكيد الطلب',  'sub': 'المطعم يجهز طلبك',       'icon': Icons.receipt_long_rounded},
      {'title': 'جاري التحضير',    'sub': 'الطاهي يعمل على طلبك',   'icon': Icons.restaurant_rounded},
      {'title': 'في الطريق إليك',  'sub': 'المندوب استلم الطلب',    'icon': Icons.delivery_dining_rounded},
      {'title': 'تم التوصيل 🎉',   'sub': 'بالهناء والشفاء!',       'icon': Icons.home_rounded},
    ];

    // ETA: إذا توفّر من OSRM نستخدمه، وإلا نقدّر
    final etaMinutes = _routeResult != null
        ? (_routeResult!.durationMinutes * (1 - _currentStep / 4)).round()
        : (3 - _currentStep) * 12;
    final eta = _currentStep >= 3 ? 'وصل! 🎉' : '$etaMinutes دقيقة';

    final distText = _routeResult != null
        ? '${_routeResult!.distanceKm.toStringAsFixed(1)} كم'
        : '—';

    final center = LatLng(
      (_restaurantLocation.latitude  + _customerLocation.latitude)  / 2,
      (_restaurantLocation.longitude + _customerLocation.longitude) / 2,
    );

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'تتبع الطلب #${widget.orderId.length > 8 ? widget.orderId.substring(0, 8) : widget.orderId}',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.black54, Colors.transparent],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          // ──── الخريطة الحقيقية ────
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: 13.5,
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.mahmoud_delivery',
                maxZoom: 19,
              ),

              // خط المسار الحقيقي من OSRM
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      strokeWidth: 5.0,
                      color: AppTheme.primaryColor.withValues(alpha: 0.85),
                    ),
                  ],
                ),

              MarkerLayer(
                markers: [
                  // 📍 موقع المطعم
                  Marker(
                    point: _restaurantLocation,
                    width: 50, height: 50,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
                      ),
                      child: const Icon(Icons.restaurant, color: Colors.white, size: 24),
                    ),
                  ),

                  // 🏠 موقع العميل
                  Marker(
                    point: _customerLocation,
                    width: 50, height: 50,
                    child: AnimatedBuilder(
                      animation: _pulseController,
                      builder: (_, __) => Transform.scale(
                        scale: 0.9 + _pulseController.value * 0.15,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
                          ),
                          child: const Icon(Icons.home, color: Colors.white, size: 24),
                        ),
                      ),
                    ),
                  ),

                  // 🛵 موقع السائق (يتحرك على المسار الحقيقي)
                  if (_currentStep >= 2)
                    Marker(
                      point: _driverLocation,
                      width: 56, height: 56,
                      child: AnimatedBuilder(
                        animation: _pulseController,
                        builder: (_, __) => Container(
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryColor.withValues(alpha: 0.4),
                                blurRadius: 12 + _pulseController.value * 8,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.delivery_dining, color: Colors.white, size: 28),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          // ──── بطاقة الطقس (أعلى اليمين) ────
          Positioned(
            top: 100,
            right: 16,
            child: _WeatherCard(
              weather: _weather,
              isLoading: _loadingWeather,
            ),
          ),

          // ──── أزرار اليسار ────
          Positioned(
            top: 100,
            left: 16,
            child: Column(
              children: [
                FloatingActionButton.extended(
                  heroTag: 'call_btn',
                  onPressed: _startSecureCall,
                  backgroundColor: Colors.green,
                  icon: const Icon(Icons.lock_outline, color: Colors.white, size: 16),
                  label: const Text('مكالمة آمنة', style: TextStyle(color: Colors.white, fontSize: 12)),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'center_btn',
                  onPressed: () => _mapController.move(center, 13.5),
                  backgroundColor: Colors.white,
                  child: const Icon(Icons.my_location, color: AppTheme.primaryColor),
                ),
              ],
            ),
          ),

          // ──── بطاقة معلومات الطلب (أسفل) ────
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 20, offset: Offset(0, -5))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
                  ),
                  const SizedBox(height: 14),

                  // ── وقت الوصول + المسافة ──
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.timer_outlined, color: AppTheme.primaryColor, size: 28),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('الوقت المتبقي', style: TextStyle(color: Colors.grey, fontSize: 12)),
                          Text(eta, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          Text(
                            _loadingRoute ? 'جاري حساب المسار...' : 'المسافة: $distText',
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ],
                      ),
                      const Spacer(),
                      SizedBox(
                        width: 48, height: 48,
                        child: CircularProgressIndicator(
                          value: _currentStep / 3,
                          strokeWidth: 4,
                          backgroundColor: Colors.grey[200],
                          valueColor: const AlwaysStoppedAnimation(AppTheme.primaryColor),
                        ),
                      ),
                    ],
                  ),

                  // ── تحذير الطقس (إن وُجد) ──
                  if (_weather != null && _weather!.isBadWeather) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _weather!.warningMessage,
                              style: const TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 8),
                  // ── ETA ذكي ──
                  ETAWidget(
                    restaurantPos: _restaurantLocation,
                    customerPos: _customerLocation,
                    restaurantCategory: 'وجبات سريعة',
                    itemCount: 2,
                  ),
                  const SizedBox(height: 10),
                  const Divider(),
                  const SizedBox(height: 6),

                  // ── مراحل الطلب ──
                  ...List.generate(steps.length, (i) {
                    final done   = i < _currentStep;
                    final active = i == _currentStep;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 400),
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: done ? Colors.green : active ? AppTheme.primaryColor : Colors.grey[200],
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              done ? Icons.check : steps[i]['icon'] as IconData,
                              color: done || active ? Colors.white : Colors.grey,
                              size: 16,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                steps[i]['title'] as String,
                                style: TextStyle(
                                  fontWeight: active ? FontWeight.bold : FontWeight.normal,
                                  color: done || active ? null : Colors.grey,
                                ),
                              ),
                              if (active)
                                Text(steps[i]['sub'] as String,
                                    style: const TextStyle(fontSize: 11, color: Colors.grey)),
                            ],
                          ),
                          if (active) ...[
                            const Spacer(),
                            const SizedBox(
                              width: 16, height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════
// بطاقة الطقس الصغيرة
// ════════════════════════════════════════════
class _WeatherCard extends StatelessWidget {
  final WeatherData? weather;
  final bool isLoading;

  const _WeatherCard({required this.weather, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: isLoading
          ? const SizedBox(
              width: 100, height: 40,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor)),
            )
          : weather == null
              ? const SizedBox.shrink()
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(weather!.weatherEmoji, style: const TextStyle(fontSize: 24)),
                    const SizedBox(width: 6),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${weather!.tempCelsius.toStringAsFixed(0)}°C',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                        ),
                        Text(
                          weather!.description,
                          style: const TextStyle(fontSize: 10, color: Colors.black54),
                        ),
                      ],
                    ),
                  ],
                ),
    );
  }
}
