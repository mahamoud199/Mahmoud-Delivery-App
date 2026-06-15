import 'package:flutter/material.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/services/biometrics_service.dart';
import 'package:mahmoud_delivery/screens/login_screen.dart';
import 'dart:async';

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});
  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  final BiometricsService _bio = BiometricsService();
  final DatabaseHelper _db = DatabaseHelper();
  bool _isShiftActive = false;
  bool _isLoading = false;
  List<Order> _availableOrders = [];
  bool _ordersLoading = false;
  String _driverName = 'السائق';
  int _completedToday = 0;
  double _earningsToday = 0;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadDriverInfo();
  }

  @override
  void dispose() { _refreshTimer?.cancel(); super.dispose(); }

  Future<void> _loadDriverInfo() async {
    final profile = await _db.getUserProfile();
    if (profile != null) {
      setState(() => _driverName = profile['name'] as String? ?? 'السائق');
    }
  }

  Future<void> _loadOrders() async {
    setState(() => _ordersLoading = true);
    final orders = await _db.getPendingOrders();
    if (mounted) {
      setState(() {
        _availableOrders = orders;
        _ordersLoading = false;
      });
    }
  }

  Future<void> _startShift() async {
    setState(() => _isLoading = true);
    final isAvailable = await _bio.isBiometricsAvailable();
    bool authenticated = false;
    if (!isAvailable) {
      // Emulator bypass
      authenticated = true;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('بصمة غير متاحة — تم الدخول للمحاكاة'), backgroundColor: Colors.orange),
      );
      }
    } else {
      authenticated = await _bio.authenticate(reason: 'الرجاء التحقق من هويتك لبدء الوردية');
    }
    setState(() => _isLoading = false);
    if (authenticated && mounted) {
      setState(() { _isShiftActive = true; _completedToday = 0; _earningsToday = 0; });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم التحقق بنجاح! الوردية بدأت 🚀'), backgroundColor: AppTheme.successColor),
      );
      _loadOrders();
      // Auto refresh orders every 30s
      _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _loadOrders());
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('فشل التحقق ❌'), backgroundColor: AppTheme.dangerColor),
      );
    }
  }

  void _endShift() {
    _refreshTimer?.cancel();
    setState(() { _isShiftActive = false; _availableOrders = []; });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم إنهاء الوردية — أنجزت $_completedToday طلبات ✅'), backgroundColor: Colors.orange),
    );
  }

  Future<void> _acceptOrder(Order order) async {
    await _db.updateOrderStatus(order.id, 'out_for_delivery');
    setState(() {
      _availableOrders.removeWhere((o) => o.id == order.id);
      _completedToday++;
      _earningsToday += order.totalAmount * 0.1; // السائق يأخذ 10%
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('✅ قبلت طلب #${order.id.substring(0, 8)} — في طريقك!'), backgroundColor: AppTheme.successColor),
    );
    }
  }

  Future<void> _rejectOrder(Order order) async {
    setState(() => _availableOrders.removeWhere((o) => o.id == order.id));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم رفض الطلب'), backgroundColor: Colors.orange),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة تحكم السائق'),
        centerTitle: true,
        backgroundColor: Theme.of(context).cardColor,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: () {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
          }),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        children: [
          // Driver Welcome
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 6))]),
            child: Row(children: [
              Container(width: 56, height: 56,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.delivery_dining, color: Colors.white, size: 32)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('مرحباً، $_driverName 👋', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                Text(_isShiftActive ? '🟢 الوردية نشطة الآن' : '🔴 خارج أوقات العمل', style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ])),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
                child: Text(_isShiftActive ? 'نشط' : 'متوقف',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ]),
          ),
          const SizedBox(height: 16),

          // Stats (only if shift active)
          if (_isShiftActive) ...[
            Row(children: [
              _statCard('طلبات اليوم', '$_completedToday', Icons.shopping_bag_outlined, AppTheme.primaryColor),
              const SizedBox(width: 10),
              _statCard('أرباح اليوم', '${_earningsToday.toStringAsFixed(0)} ج.س', Icons.monetization_on_outlined, AppTheme.successColor),
            ]),
            const SizedBox(height: 16),
          ],

          // Action button
          SizedBox(
            width: double.infinity,
            height: 54,
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                : ElevatedButton.icon(
                    onPressed: _isShiftActive ? _endShift : _startShift,
                    icon: Icon(_isShiftActive ? Icons.stop_circle_outlined : Icons.fingerprint_rounded, color: Colors.white),
                    label: Text(
                      _isShiftActive ? 'إنهاء الوردية' : 'بدء الوردية (تحقق بيومتري)',
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isShiftActive ? AppTheme.dangerColor : AppTheme.primaryColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
          ),
          const SizedBox(height: 24),

          // Available orders
          if (_isShiftActive) ...[
            Row(children: [
              Container(width: 4, height: 20, decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 10),
              Text('الطلبات المتاحة', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 16, fontWeight: FontWeight.bold)),
              const Spacer(),
              IconButton(icon: const Icon(Icons.refresh_rounded, size: 20), onPressed: _loadOrders, color: AppTheme.primaryColor),
            ]),
            const SizedBox(height: 10),
            if (_ordersLoading)
              const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: AppTheme.primaryColor)))
            else if (_availableOrders.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16), border: Border.all(color: Theme.of(context).dividerColor)),
                child: Column(children: [
                  Icon(Icons.inbox_rounded, size: 48, color: Colors.grey.withValues(alpha: 0.4)),
                  const SizedBox(height: 10),
                  const Text('لا توجد طلبات متاحة الآن', style: TextStyle(color: AppTheme.subTextColor)),
                  const Text('سيتم إشعارك عند وصول طلبات جديدة', style: TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
                ]),
              )
            else
              ..._availableOrders.map((order) => _orderCard(order)),
          ],
        ],
      ),
    );
  }

  Widget _orderCard(Order order) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.shopping_bag_rounded, color: Colors.white, size: 20)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('طلب #${order.id.length > 10 ? order.id.substring(0, 10) : order.id}',
                style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold)),
            Text('المبلغ: ${order.totalAmount.toStringAsFixed(0)} ج.س • أرباحك: ${(order.totalAmount * 0.1).toStringAsFixed(0)} ج.س',
                style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: AppTheme.warningColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
            child: Text(order.status == 'pending' ? '⏳ قيد الانتظار' : '🍳 جاهز',
                style: const TextStyle(color: AppTheme.warningColor, fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton(
            onPressed: () => _rejectOrder(order),
            style: OutlinedButton.styleFrom(foregroundColor: AppTheme.dangerColor, side: const BorderSide(color: AppTheme.dangerColor), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: const Text('رفض'),
          )),
          const SizedBox(width: 10),
          Expanded(flex: 2, child: ElevatedButton(
            onPressed: () => _acceptOrder(order),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.successColor, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: const Text('قبول الطلب ✅', style: TextStyle(fontWeight: FontWeight.bold)),
          )),
        ]),
      ]),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Expanded(child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withValues(alpha: 0.2))),
      child: Column(children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 6),
        Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
        Text(label, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 11), textAlign: TextAlign.center),
      ]),
    ));
  }
}
