import 'package:flutter/material.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';

class AdminOrdersTab extends StatefulWidget {
  final List<Order> orders;
  final List<Restaurant> restaurants;
  final List<AppUser> users;
  final DatabaseHelper dbHelper;
  final Future<void> Function() onRefresh;
  final void Function(String msg, {bool isError}) showSnack;

  const AdminOrdersTab({
    super.key,
    required this.orders,
    required this.restaurants,
    required this.users,
    required this.dbHelper,
    required this.onRefresh,
    required this.showSnack,
  });

  @override
  State<AdminOrdersTab> createState() => _AdminOrdersTabState();
}

class _AdminOrdersTabState extends State<AdminOrdersTab> {
  String _ordersFilter = 'all';
  String _searchQuery = '';
  late List<Order> _localOrders;

  @override
  void initState() {
    super.initState();
    _localOrders = List.from(widget.orders);
  }

  @override
  void didUpdateWidget(AdminOrdersTab old) {
    super.didUpdateWidget(old);
    // Sync local state when parent refreshes
    if (old.orders != widget.orders) {
      setState(() => _localOrders = List.from(widget.orders));
    }
  }

  List<Order> get _filteredOrders {
    var orders = _ordersFilter == 'all'
        ? _localOrders
        : _localOrders.where((o) => o.status == _ordersFilter).toList();
    if (_searchQuery.isNotEmpty) {
      orders = orders.where((o) =>
        o.id.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        _getRestaurantName(o.restaurantId).contains(_searchQuery) ||
        _getUserName(o.userId).contains(_searchQuery)).toList();
    }
    return orders;
  }

  String _getRestaurantName(String id) {
    try { return widget.restaurants.firstWhere((r) => r.id == id).name; }
    catch (_) { return 'مطعم'; }
  }

  String _getUserName(String id) {
    try { return widget.users.firstWhere((u) => u.id == id).fullName; }
    catch (_) { return 'مستخدم'; }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: _localOrders.isEmpty
              ? _buildEmptyState()
              : _filteredOrders.isEmpty
                  ? Center(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.search_off_rounded, size: 56, color: Colors.grey[400]),
                        const SizedBox(height: 12),
                        const Text('لا توجد نتائج', style: TextStyle(color: AppTheme.subTextColor)),
                      ]),
                    )
                  : RefreshIndicator(
                      onRefresh: widget.onRefresh,
                      color: AppTheme.primaryColor,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                        itemCount: _filteredOrders.length,
                        itemBuilder: (ctx, i) => _orderCard(ctx, _filteredOrders[i]),
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        children: [
          // Stats row
          Row(children: [
            _statChip('الكل', _localOrders.length, 'all', Colors.grey),
            const SizedBox(width: 8),
            _statChip('انتظار', _localOrders.where((o) => o.status == 'pending').length, 'pending', Colors.orange),
            const SizedBox(width: 8),
            _statChip('تحضير', _localOrders.where((o) => o.status == 'preparing').length, 'preparing', Colors.blue),
            const SizedBox(width: 8),
            _statChip('توصيل', _localOrders.where((o) => o.status == 'out_for_delivery').length, 'out_for_delivery', Colors.purple),
            const SizedBox(width: 8),
            _statChip('تم', _localOrders.where((o) => o.status == 'delivered').length, 'delivered', AppTheme.successColor),
          ]),
          const SizedBox(height: 10),
          // Search
          TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'ابحث بالمطعم أو المستخدم أو رقم الطلب...',
              hintStyle: const TextStyle(fontSize: 13),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              filled: true,
              fillColor: Theme.of(context).scaffoldBackgroundColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statChip(String label, int count, String filter, Color color) {
    final isSelected = _ordersFilter == filter;
    return GestureDetector(
      onTap: () => setState(() => _ordersFilter = filter),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? color : Colors.grey.withValues(alpha: 0.3)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label, style: TextStyle(color: isSelected ? color : AppTheme.subTextColor, fontSize: 11, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(color: isSelected ? color : Colors.grey.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(10)),
            child: Text('$count', style: TextStyle(color: isSelected ? Colors.white : AppTheme.subTextColor, fontSize: 10, fontWeight: FontWeight.bold)),
          ),
        ]),
      ),
    );
  }

  Widget _orderCard(BuildContext context, Order order) {
    final statusInfo = _statusInfo(order.status);
    final restaurantName = _getRestaurantName(order.restaurantId);
    final userName = _getUserName(order.userId);
    final shortId = order.id.length > 8 ? order.id.substring(0, 8) : order.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(children: [
        // Header
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: (statusInfo['color'] as Color).withValues(alpha: 0.06),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: (statusInfo['color'] as Color).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(statusInfo['icon'] as IconData, color: statusInfo['color'] as Color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(restaurantName, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 14)),
              Text('#$shortId', style: const TextStyle(color: AppTheme.subTextColor, fontSize: 11)),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusInfo['color'] as Color,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(statusInfo['label'] as String,
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          ]),
        ),
        // Body
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(children: [
            Row(children: [
              const Icon(Icons.person_outline_rounded, size: 14, color: AppTheme.subTextColor),
              const SizedBox(width: 6),
              Text(userName, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
              const Spacer(),
              Text('${order.totalAmount.toStringAsFixed(0)} ج.س',
                style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 16)),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.access_time_rounded, size: 14, color: AppTheme.subTextColor),
              const SizedBox(width: 6),
              Text(_formatDate(order.createdAt), style: const TextStyle(color: AppTheme.subTextColor, fontSize: 11)),
            ]),
            const SizedBox(height: 12),
            Divider(color: Theme.of(context).dividerColor, height: 0),
            const SizedBox(height: 10),
            // Quick status buttons
            Row(children: [
              _quickStatusBtn(order, 'pending', 'انتظار', Colors.orange),
              const SizedBox(width: 6),
              _quickStatusBtn(order, 'preparing', 'تحضير', Colors.blue),
              const SizedBox(width: 6),
              _quickStatusBtn(order, 'out_for_delivery', 'توصيل', Colors.purple),
              const SizedBox(width: 6),
              _quickStatusBtn(order, 'delivered', 'تسليم', AppTheme.successColor),
              const SizedBox(width: 6),
              _quickStatusBtn(order, 'cancelled', 'إلغاء', AppTheme.dangerColor),
              const Spacer(),
              _deleteBtn(order),
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _quickStatusBtn(Order order, String statusValue, String label, Color color) {
    final isActive = order.status == statusValue;
    return GestureDetector(
      onTap: isActive ? null : () async {
        // Instant local update
        setState(() {
          final idx = _localOrders.indexWhere((o) => o.id == order.id);
          if (idx != -1) {
            _localOrders[idx] = Order(
              id: order.id,
              userId: order.userId,
              restaurantId: order.restaurantId,
              items: order.items,
              totalAmount: order.totalAmount,
              status: statusValue,
              createdAt: order.createdAt,
            );
          }
        });
        // Persist to DB silently
        await widget.dbHelper.updateOrderStatus(order.id, statusValue);
        widget.showSnack('تم تحديث الحالة إلى $label');
        // Background sync (no loading spinner)
        widget.onRefresh();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: isActive ? color : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: isActive ? 1 : 0.4)),
        ),
        child: Text(label,
          style: TextStyle(
            color: isActive ? Colors.white : color,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          )),
      ),
    );
  }

  Widget _deleteBtn(Order order) {
    return GestureDetector(
      onTap: () => _confirmDelete(order),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppTheme.dangerColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.dangerColor.withValues(alpha: 0.3)),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: AppTheme.dangerColor, size: 16),
      ),
    );
  }

  void _confirmDelete(Order order) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('حذف الطلب'),
        content: const Text('هل أنت متأكد من حذف هذا الطلب؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerColor, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(context);
              setState(() => _localOrders.removeWhere((o) => o.id == order.id));
              await widget.dbHelper.deleteOrder(order.id);
              widget.showSnack('تم حذف الطلب بنجاح');
              widget.onRefresh();
            },
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      ShaderMask(
        shaderCallback: (b) => AppTheme.primaryGradient().createShader(b),
        child: const Icon(Icons.receipt_long_rounded, size: 64, color: Colors.white),
      ),
      const SizedBox(height: 16),
      const Text('لا توجد طلبات', style: TextStyle(color: AppTheme.subTextColor, fontSize: 15)),
    ]));
  }

  Map<String, dynamic> _statusInfo(String status) {
    switch (status) {
      case 'pending':    return {'label': 'انتظار', 'color': Colors.orange, 'icon': Icons.hourglass_top_rounded};
      case 'preparing':  return {'label': 'تحضير', 'color': Colors.blue, 'icon': Icons.restaurant_rounded};
      case 'out_for_delivery': return {'label': 'في الطريق', 'color': Colors.purple, 'icon': Icons.delivery_dining_rounded};
      case 'delivered':  return {'label': 'تم التسليم', 'color': AppTheme.successColor, 'icon': Icons.check_circle_rounded};
      case 'cancelled':  return {'label': 'ملغي', 'color': AppTheme.dangerColor, 'icon': Icons.cancel_rounded};
      default:           return {'label': status, 'color': Colors.grey, 'icon': Icons.info_outline};
    }
  }

  String _formatDate(DateTime date) {
    final months = ['يناير','فبراير','مارس','أبريل','مايو','يونيو','يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر'];
    final h = date.hour > 12 ? date.hour - 12 : date.hour == 0 ? 12 : date.hour;
    final p = date.hour >= 12 ? 'م' : 'ص';
    return '${date.day} ${months[date.month - 1]} - $h:${date.minute.toString().padLeft(2, '0')} $p';
  }
}
