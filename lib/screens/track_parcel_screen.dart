import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'dart:async';
import 'dart:math';

class TrackParcelScreen extends StatefulWidget {
  final String? parcelId;
  const TrackParcelScreen({super.key, this.parcelId});

  @override
  State<TrackParcelScreen> createState() => _TrackParcelScreenState();
}

class _TrackParcelScreenState extends State<TrackParcelScreen> with TickerProviderStateMixin {
  final DatabaseHelper _db = DatabaseHelper();
  List<Map<String, dynamic>> _parcels = [];
  Map<String, dynamic>? _activeParcell;
  bool _isLoading = true;

  // خريطة: موقع السائق يتحرك تدريجياً
  LatLng _driverPos = const LatLng(15.5527, 32.5324);
  final LatLng _destination = const LatLng(15.5880, 32.5500);
  Timer? _movementTimer;
  int _moveStep = 0;
  late AnimationController _pulseCtrl;

  String _currentStatus = 'pending';
  final List<String> _statusFlow = ['pending', 'picked_up', 'out_for_delivery', 'delivered'];
  int _statusIdx = 1; // start at picked_up

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);
    _loadParcels();
  }

  @override
  void dispose() {
    _movementTimer?.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadParcels() async {
    final profile = await _db.getUserProfile();
    final uid = profile?['uid'] as String? ?? 'cust_1';
    final parcels = await _db.getUserParcels(uid);
    if (mounted) {
      setState(() {
        _parcels = parcels;
        if (parcels.isNotEmpty) {
          _activeParcell = widget.parcelId != null
              ? parcels.firstWhere((p) => p['id'] == widget.parcelId, orElse: () => parcels.first)
              : parcels.first;
          _currentStatus = _activeParcell?['status'] as String? ?? 'pending';
          _statusIdx = _statusFlow.indexOf(_currentStatus).clamp(0, 3);
        }
        _isLoading = false;
      });
      _startDriverSimulation();
    }
  }

  void _startDriverSimulation() {
    // حرّك السائق تدريجياً من الموقع الحالي إلى الوجهة
    _movementTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted) return;
      setState(() {
        _moveStep++;
        _driverPos = LatLng(
          _driverPos.latitude + (_destination.latitude - _driverPos.latitude) * 0.05 + (Random().nextDouble() - 0.5) * 0.001,
          _driverPos.longitude + (_destination.longitude - _driverPos.longitude) * 0.05 + (Random().nextDouble() - 0.5) * 0.001,
        );
        // Progress the status
        if (_moveStep % 8 == 0 && _statusIdx < _statusFlow.length - 1) {
          _statusIdx++;
          _currentStatus = _statusFlow[_statusIdx];
        }
      });
    });
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'pending': return '⏳ قيد الانتظار';
      case 'picked_up': return '📦 تم الاستلام';
      case 'out_for_delivery': return '🚴 في الطريق إليك';
      case 'delivered': return '✅ تم التسليم';
      default: return s;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تتبع الطرد'),
        centerTitle: true,
        backgroundColor: Theme.of(context).cardColor,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : _parcels.isEmpty
              ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey.withValues(alpha: 0.4)),
                  const SizedBox(height: 16),
                  const Text('لا توجد طرود مرسلة بعد', style: TextStyle(color: AppTheme.subTextColor, fontSize: 18)),
                  const SizedBox(height: 8),
                  const Text('أرسل طرداً أولاً من الصفحة الرئيسية', style: TextStyle(color: AppTheme.subTextColor)),
                ]))
              : Column(children: [
                  // Map
                  Expanded(
                    flex: 5,
                    child: FlutterMap(
                      options: MapOptions(initialCenter: _driverPos, initialZoom: 13),
                      children: [
                        TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.mahmoud.delivery'),
                        PolylineLayer(polylines: [
                          Polyline(points: [_driverPos, _destination], strokeWidth: 3, color: AppTheme.primaryColor, isDotted: true),
                        ]),
                        MarkerLayer(markers: [
                          // Driver marker
                          Marker(
                            point: _driverPos, width: 50, height: 50,
                            child: AnimatedBuilder(
                              animation: _pulseCtrl,
                              builder: (_, __) => Transform.scale(
                                scale: 0.9 + _pulseCtrl.value * 0.1,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryColor,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                    boxShadow: [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.4), blurRadius: 12, spreadRadius: 2)],
                                  ),
                                  child: const Icon(Icons.directions_bike_rounded, color: Colors.white, size: 26),
                                ),
                              ),
                            ),
                          ),
                          // Destination
                          Marker(
                            point: _destination, width: 44, height: 44,
                            child: Container(
                              decoration: BoxDecoration(color: AppTheme.successColor, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                              child: const Icon(Icons.home_rounded, color: Colors.white, size: 22),
                            ),
                          ),
                        ]),
                      ],
                    ),
                  ),
                  // Info Panel
                  Expanded(
                    flex: 4,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, -3))],
                      ),
                      child: ListView(physics: const BouncingScrollPhysics(), children: [
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('رقم الطرد', style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                            Text(_activeParcell?['id']?.toString().substring(0, min(14, (_activeParcell?['id']?.toString().length ?? 14))) ?? '-',
                                style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 13)),
                          ]),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(20)),
                            child: Text(_statusLabel(_currentStatus), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ]),
                        const SizedBox(height: 16),
                        // Status steps
                        ..._statusFlow.asMap().entries.map((e) {
                          final idx = e.key;
                          final s = e.value;
                          final done = idx <= _statusIdx;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(children: [
                              Container(
                                width: 28, height: 28,
                                decoration: BoxDecoration(
                                  color: done ? AppTheme.primaryColor : Colors.grey[300],
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(done ? Icons.check_rounded : Icons.radio_button_unchecked_rounded, color: Colors.white, size: 16),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Text(_statusLabel(s), style: TextStyle(
                                fontWeight: idx == _statusIdx ? FontWeight.bold : FontWeight.normal,
                                color: done ? Theme.of(context).textTheme.bodyLarge!.color! : Colors.grey[400],
                              ))),
                            ]),
                          );
                        }),
                        const Divider(height: 20),
                        // Driver info
                        Row(children: [
                          CircleAvatar(radius: 22, backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                              child: const Icon(Icons.person, color: AppTheme.primaryColor)),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('محمد عمر', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold)),
                            const Text('مندوب التوصيل', style: TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
                          ])),
                          IconButton(icon: const Icon(Icons.phone_rounded, color: AppTheme.primaryColor), onPressed: () {}),
                          IconButton(icon: const Icon(Icons.message_rounded, color: AppTheme.primaryColor), onPressed: () {}),
                        ]),
                      ]),
                    ),
                  ),
                ]),
    );
  }
}
