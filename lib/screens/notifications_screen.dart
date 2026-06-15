import 'package:flutter/material.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/models/app_models.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> _notifications = [];
  final Set<int> _readIds = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _buildNotifications();
  }

  /// يبني قائمة الإشعارات من سجل الطلبات الحقيقية + إشعارات ثابتة
  Future<void> _buildNotifications() async {
    try {
      final profile = await _dbHelper.getUserProfile();
      final uid = profile?['uid'] as String?;

      List<Order> orders = [];
      if (uid != null && uid.isNotEmpty) {
        orders = await _dbHelper.getUserOrders(uid);
      } else {
        orders = [];
      }

      // جلب أسماء المطاعم
      final restaurants = await _dbHelper.getRestaurants();
      final namesMap = <String, String>{};
      for (final r in restaurants) { namesMap[r.id] = r.name; }

      final notifs = <Map<String, dynamic>>[];
      int id = 1;

      // إشعارات من الطلبات الحقيقية
      for (final order in orders.take(8)) {
        final restName = namesMap[order.restaurantId] ?? 'مطعم محمود';
        final shortId = order.id.length > 6 ? order.id.substring(0, 6) : order.id;
        final notif = _orderToNotification(id++, order, restName, shortId);
        if (notif != null) notifs.add(notif);
      }

      // تمت إزالة الإشعارات الثابتة لجعلها واقعية

      if (mounted) {
        setState(() {
          _notifications = notifs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Map<String, dynamic>? _orderToNotification(int id, Order order, String restName, String shortId) {
    switch (order.status) {
      case 'pending':
        return {
          'id': id, 'title': 'تم استلام طلبك ⏳',
          'description': 'طلبك #$shortId من $restName قيد المراجعة.',
          'time': _timeAgo(order.createdAt), 'icon': Icons.hourglass_top_rounded,
          'color': Colors.orange, 'isRead': false,
        };
      case 'preparing':
        return {
          'id': id, 'title': 'يتم تحضير طلبك 🍳',
          'description': 'طلبك #$shortId من $restName يُحضَّر الآن.',
          'time': _timeAgo(order.createdAt), 'icon': Icons.restaurant_rounded,
          'color': Colors.blue, 'isRead': false,
        };
      case 'out_for_delivery':
        return {
          'id': id, 'title': 'المندوب في الطريق إليك 🚴',
          'description': 'طلبك #$shortId من $restName على الطريق وسيصلك قريباً.',
          'time': _timeAgo(order.createdAt), 'icon': Icons.delivery_dining,
          'color': Colors.purple, 'isRead': false,
        };
      case 'delivered':
        return {
          'id': id, 'title': 'تم تسليم طلبك بنجاح ✅',
          'description': 'تم تسليم طلبك #$shortId من $restName. استمتع بوجبتك!',
          'time': _timeAgo(order.createdAt), 'icon': Icons.home_rounded,
          'color': AppTheme.successColor, 'isRead': true,
        };
      case 'cancelled':
        return {
          'id': id, 'title': 'تم إلغاء طلبك ❌',
          'description': 'تم إلغاء طلبك #$shortId من $restName.',
          'time': _timeAgo(order.createdAt), 'icon': Icons.cancel_rounded,
          'color': AppTheme.dangerColor, 'isRead': true,
        };
      default:
        return null;
    }
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1)   return 'الآن';
    if (diff.inMinutes < 60)  return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24)    return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays < 7)      return 'منذ ${diff.inDays} يوم';
    return 'منذ ${diff.inDays ~/ 7} أسبوع';
  }

  int get _unreadCount => _notifications.where((n) => !(n['isRead'] as bool) && !_readIds.contains(n['id'])).length;

  void _markAllAsRead() {
    setState(() {
      for (var n in _notifications) { n['isRead'] = true; }
      _readIds.addAll(_notifications.map((n) => n['id'] as int));
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('تم تحديد جميع الإشعارات كمقروءة'),
      backgroundColor: AppTheme.successColor,
    ));
  }

  void _markAsRead(int id) => setState(() {
    final n = _notifications.firstWhere((n) => n['id'] == id, orElse: () => {});
    if (n.isNotEmpty) { n['isRead'] = true; _readIds.add(id); }
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Row(mainAxisSize: MainAxisSize.min, children: [
          const Text('الإشعارات'),
          if (_unreadCount > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: AppTheme.dangerColor, borderRadius: BorderRadius.circular(12)),
              child: Text('$_unreadCount', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ],
        ]),
        centerTitle: true,
        actions: [
          if (_unreadCount > 0)
            TextButton(onPressed: _markAllAsRead, child: const Text('تحديد الكل كمقروء', style: TextStyle(fontSize: 12))),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              setState(() => _isLoading = true);
              _buildNotifications();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : RefreshIndicator(
              onRefresh: _buildNotifications,
              color: AppTheme.primaryColor,
              child: _notifications.isEmpty
                  ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.notifications_none_rounded, size: 80, color: Colors.grey.withValues(alpha: 0.4)),
                      const SizedBox(height: 16),
                      const Text('لا توجد إشعارات', style: TextStyle(color: AppTheme.subTextColor, fontSize: 18)),
                    ]))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                      itemCount: _notifications.length,
                      itemBuilder: (ctx, i) {
                        final notif = _notifications[i];
                        final isRead = (notif['isRead'] as bool) || _readIds.contains(notif['id']);
                        return _buildNotificationItem(
                          id: notif['id'], title: notif['title'], description: notif['description'],
                          time: notif['time'], icon: notif['icon'], color: notif['color'], isRead: isRead,
                        );
                      },
                    ),
            ),
    );
  }

  Widget _buildNotificationItem({
    required int id, required String title, required String description,
    required String time, required IconData icon, required Color color, required bool isRead,
  }) {
    return GestureDetector(
      onTap: () => _markAsRead(id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isRead ? Theme.of(context).cardColor : color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isRead ? Theme.of(context).dividerColor : color.withValues(alpha: 0.3), width: isRead ? 1 : 1.5),
          boxShadow: isRead ? [] : [BoxShadow(color: color.withValues(alpha: 0.1), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(title, style: TextStyle(fontSize: 15, fontWeight: isRead ? FontWeight.w600 : FontWeight.bold))),
              if (!isRead)
                Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.primaryColor, shape: BoxShape.circle)),
            ]),
            const SizedBox(height: 6),
            Text(description, style: TextStyle(
              color: isRead ? AppTheme.subTextColor : Theme.of(context).textTheme.bodyMedium?.color,
              fontSize: 13, height: 1.4,
            )),
            const SizedBox(height: 8),
            Row(children: [
              Icon(Icons.access_time_rounded, size: 12, color: Colors.grey[500]),
              const SizedBox(width: 4),
              Text(time, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
            ]),
          ])),
        ]),
      ),
    );
  }
}
