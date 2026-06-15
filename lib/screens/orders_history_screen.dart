
import 'package:flutter/material.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/screens/order_tracking_screen.dart';

class OrdersHistoryScreen extends StatefulWidget {
  final String? userId; // إذا null يحمل كل الطلبات (للمدير فقط)
  const OrdersHistoryScreen({super.key, this.userId});

  @override
  State<OrdersHistoryScreen> createState() => _OrdersHistoryScreenState();
}

class _OrdersHistoryScreenState extends State<OrdersHistoryScreen>
    with SingleTickerProviderStateMixin {
  final _dbHelper = DatabaseHelper();
  late TabController _tabController;
  List<Order> _allOrders = [];
  Map<String, String> _restaurantNames = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadOrders();
  }+++++++++99

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadOrders() async {
    try {
      List<Order> orders;

      if (widget.userId != null && widget.userId!.isNotEmpty) {
        // طلبات المستخدم الحالي فقط
        orders = await _dbHelper.getUserOrders(widget.userId!);
      } else {
        // محاولة قراءة userId من SharedPreferences
        final profile = await _dbHelper.getUserProfile();
        final uid = profile?['uid'] as String?;
        if (uid != null && uid.isNotEmpty) {
          orders = await _dbHelper.getUserOrders(uid);
        } else {
          orders = [];
        }
      }

      // تحميل أسماء المطاعم
      final restaurants = await _dbHelper.getRestaurants();
      final namesMap = <String, String>{};
      for (final r in restaurants) {
        namesMap[r.id] = r.name;
      }

      if (mounted) {
        setState(() {
          _allOrders = orders;
          _restaurantNames = namesMap;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Order> get _activeOrders => _allOrders
      .where((o) => o.status == 'pending' || o.status == 'preparing' || o.status == 'out_for_delivery')
      .toList();

  List<Order> get _completedOrders =>
      _allOrders.where((o) => o.status == 'delivered').toList();

  List<Order> get _cancelledOrders =>
      _allOrders.where((o) => o.status == 'cancelled').toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('طلباتي'),
        centerTitle: true,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: AppTheme.subTextColor,
          tabs: [
            Tab(text: 'النشطة (${_activeOrders.length})'),
            Tab(text: 'المكتملة (${_completedOrders.length})'),
            Tab(text: 'الملغاة (${_cancelledOrders.length})'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOrderList(_activeOrders, isActive: true),
                _buildOrderList(_completedOrders),
                _buildOrderList(_cancelledOrders, isCancelled: true),
              ],
            ),
    );
  }

  Widget _buildOrderList(List<Order> orders, {bool isActive = false, bool isCancelled = false}) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isActive ? Icons.receipt_long_outlined : isCancelled ? Icons.cancel_outlined : Icons.check_circle_outline,
              size: 80,
              color: Colors.grey.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              isActive ? 'لا توجد طلبات نشطة' : isCancelled ? 'لا توجد طلبات ملغاة' : 'لا توجد طلبات مكتملة',
              style: const TextStyle(color: AppTheme.subTextColor, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadOrders,
      color: AppTheme.primaryColor,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        itemCount: orders.length,
        itemBuilder: (context, index) => _buildOrderCard(orders[index]),
      ),
    );
  }

  Widget _buildOrderCard(Order order) {
    final statusInfo = _getStatusInfo(order.status);
    final restaurantName = _restaurantNames[order.restaurantId] ?? 'مطعم محمود';
    final isActive = order.status == 'pending' || order.status == 'preparing' || order.status == 'out_for_delivery';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: (statusInfo['color'] as Color).withValues(alpha: 0.08),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (statusInfo['color'] as Color).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(statusInfo['icon'] as IconData, color: statusInfo['color'] as Color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(restaurantName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(
                    'طلب #${order.id.substring(0, order.id.length > 8 ? 8 : order.id.length)}',
                    style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12),
                  ),
                ])),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: statusInfo['color'] as Color, borderRadius: BorderRadius.circular(20)),
                  child: Text(statusInfo['label'] as String,
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          // Body
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Row(children: [
                  const Icon(Icons.calendar_today_outlined, size: 14, color: AppTheme.subTextColor),
                  const SizedBox(width: 4),
                  Text(_formatDate(order.createdAt), style: const TextStyle(color: AppTheme.subTextColor, fontSize: 13)),
                ]),
                Text('${order.totalAmount.toStringAsFixed(0)} ج.س',
                  style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 18)),
              ]),
              const SizedBox(height: 12),
              if (isActive)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => OrderTrackingScreen(orderId: order.id))),
                    icon: const Icon(Icons.location_on, size: 16, color: Colors.white),
                    label: const Text('تتبع الطلب', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _reorder(order),
                    icon: const Icon(Icons.replay_rounded, size: 16),
                    label: const Text('إعادة الطلب'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryColor,
                      side: const BorderSide(color: AppTheme.primaryColor),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
            ]),
          ),
        ],
      ),
    );
  }

  Future<void> _reorder(Order order) async {
    try {
      // إنشاء طلب جديد بنفس بيانات الطلب القديم
      final profile = await _dbHelper.getUserProfile();
      final uid = profile?['uid'] as String? ?? order.userId;

      final newOrder = Order(
        id: 'ord_${DateTime.now().millisecondsSinceEpoch}',
        userId: uid,
        restaurantId: order.restaurantId,
        items: order.items,
        totalAmount: order.totalAmount,
        status: 'pending',
        createdAt: DateTime.now(),
      );

      await _dbHelper.createOrder(newOrder);
      await _loadOrders();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('تم إعادة الطلب بنجاح! ✅'),
          backgroundColor: AppTheme.successColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
        // الانتقال لتبويب الطلبات النشطة
        _tabController.animateTo(0);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('حدث خطأ أثناء إعادة الطلب'),
          backgroundColor: AppTheme.dangerColor,
        ));
      }
    }
  }

  Map<String, dynamic> _getStatusInfo(String status) {
    switch (status) {
      case 'pending':          return {'label': 'قيد المعالجة', 'color': Colors.orange, 'icon': Icons.hourglass_top_rounded};
      case 'preparing':        return {'label': 'يتم التحضير', 'color': Colors.blue, 'icon': Icons.restaurant_rounded};
      case 'out_for_delivery': return {'label': 'في الطريق', 'color': Colors.purple, 'icon': Icons.delivery_dining};
      case 'delivered':        return {'label': 'تم التسليم', 'color': AppTheme.successColor, 'icon': Icons.check_circle_rounded};
      case 'cancelled':        return {'label': 'ملغي', 'color': AppTheme.dangerColor, 'icon': Icons.cancel_rounded};
      default:                 return {'label': status, 'color': Colors.grey, 'icon': Icons.info_outline};
    }
  }

  String _formatDate(DateTime date) {
    final months = ['يناير','فبراير','مارس','أبريل','مايو','يونيو','يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر'];
    final h = date.hour > 12 ? date.hour - 12 : date.hour == 0 ? 12 : date.hour;
    final p = date.hour >= 12 ? 'م' : 'ص';
    return '${date.day} ${months[date.month - 1]} - $h:${date.minute.toString().padLeft(2, '0')} $p';
  }
}
