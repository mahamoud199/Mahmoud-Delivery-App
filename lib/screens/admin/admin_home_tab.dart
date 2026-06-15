import 'package:flutter/material.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/app_models.dart';

class AdminHomeTab extends StatelessWidget {
  final List<Restaurant> restaurants;
  final List<Order> orders;
  final Map<String, dynamic> stats;

  const AdminHomeTab({
    super.key,
    required this.restaurants,
    required this.orders,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'صباح الخير 🌅'
        : hour < 17
            ? 'مساء النهار 🌤'
            : 'مساء الخير 🌙';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
      physics: const BouncingScrollPhysics(),
      children: [
        _glassCard(
          context: context,
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient(),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.person_rounded, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(greeting,
                      style: const TextStyle(color: AppTheme.subTextColor, fontSize: 13)),
                  Text('مدير محمود',
                      style: TextStyle(
                          color: Theme.of(context).textTheme.bodyLarge!.color!,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                ],
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('آخر تحديث',
                      style: TextStyle(color: Colors.grey, fontSize: 10)),
                  Text(
                    '${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                        color: AppTheme.accentColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _sectionHeader(context, '📊 إحصائيات النظام'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                context: context,
                title: 'إجمالي الطلبات',
                value: stats['orders_count'].toString(),
                icon: Icons.shopping_bag_rounded,
                gradient: AppTheme.primaryGradient(),
                subtitle: 'طلب في قاعدة البيانات',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _kpiCard(
                context: context,
                title: 'الإيرادات',
                value: (stats['total_revenue'] as double).toStringAsFixed(0),
                icon: Icons.monetization_on_rounded,
                gradient: AppTheme.successGradient(),
                subtitle: 'ج.س إجمالي',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                context: context,
                title: 'المستخدمون',
                value: stats['users_count'].toString(),
                icon: Icons.people_alt_rounded,
                gradient: AppTheme.warningGradient(),
                subtitle: 'مسجلون في النظام',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _kpiCard(
                context: context,
                title: 'المطاعم',
                value: restaurants.length.toString(),
                icon: Icons.store_rounded,
                gradient: AppTheme.dangerGradient(),
                subtitle: 'مطعم نشط',
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _sectionHeader(context, '🔥 حالة النظام'),
        const SizedBox(height: 12),
        _glassCard(
          context: context,
          child: Column(
            children: [
              _statusRow(context, 'قاعدة البيانات', 'متصلة', AppTheme.successColor, Icons.storage_rounded),
              Divider(color: Theme.of(context).dividerColor, height: 24),
              _statusRow(context, 'خدمة الطلبات', 'نشطة', AppTheme.successColor, Icons.local_shipping_rounded),
              Divider(color: Theme.of(context).dividerColor, height: 24),
              _statusRow(context, 'المصادقة', 'محمية', AppTheme.accentColor, Icons.lock_rounded),
              Divider(color: Theme.of(context).dividerColor, height: 24),
              _statusRow(context, 'الدفع الإلكتروني', 'فعّال', AppTheme.successColor, Icons.credit_card_rounded),
            ],
          ),
        ),
        const SizedBox(height: 24),
        if (orders.isNotEmpty) ...[
          _sectionHeader(context, '🕐 آخر الطلبات'),
          const SizedBox(height: 12),
          ...orders.take(4).map((o) => _miniOrderCard(context, o)),
        ],
      ],
    );
  }

  Widget _statusRow(BuildContext context, String label, String status, Color color, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Text(label,
            style: TextStyle(
                color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 14)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(status,
                  style: TextStyle(
                      color: color, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _miniOrderCard(BuildContext context, Order o) {
    final statusInfo = _getStatusInfo(o.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (statusInfo['color'] as Color).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(statusInfo['icon'] as IconData,
                color: statusInfo['color'] as Color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('طلب #${o.id.substring(0, 8)}',
                    style: TextStyle(
                        color: Theme.of(context).textTheme.bodyLarge!.color!,
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
                Text('${o.totalAmount.toStringAsFixed(0)} ج.س',
                    style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: (statusInfo['color'] as Color).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(statusInfo['label'] as String,
                style: TextStyle(
                    color: statusInfo['color'] as Color,
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _glassCard({required BuildContext context, required Widget child, LinearGradient? gradient}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: gradient,
        color: gradient == null ? Theme.of(context).cardColor : null,
        borderRadius: BorderRadius.circular(16),
        border: gradient == null ? Border.all(color: Theme.of(context).dividerColor) : null,
        boxShadow: gradient != null
            ? [
                BoxShadow(
                  color: AppTheme.primaryColor.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }

  Widget _kpiCard({
    required BuildContext context,
    required String title,
    required String value,
    required IconData icon,
    required LinearGradient gradient,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: gradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              const Spacer(),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  gradient: gradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: (gradient.colors.first).withValues(alpha: 0.5),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ShaderMask(
            shaderCallback: (b) => gradient.createShader(b),
            child: Text(
              value,
              style: const TextStyle(
                  color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 2),
          Text(title,
              style: TextStyle(
                  color: Theme.of(context).textTheme.bodyLarge!.color!,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
          Text(subtitle,
              style: const TextStyle(color: Colors.grey, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient(),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(title,
            style: TextStyle(
                color: Theme.of(context).textTheme.bodyLarge!.color!,
                fontSize: 16,
                fontWeight: FontWeight.bold)),
      ],
    );
  }

  Map<String, dynamic> _getStatusInfo(String status) {
    switch (status) {
      case 'pending':
        return {'label': 'قيد الانتظار', 'color': AppTheme.warningColor, 'icon': Icons.hourglass_empty_rounded};
      case 'preparing':
        return {'label': 'جاري التجهيز', 'color': AppTheme.primaryColor, 'icon': Icons.restaurant_rounded};
      case 'out_for_delivery':
        return {'label': 'في الطريق', 'color': AppTheme.accentColor, 'icon': Icons.delivery_dining_rounded};
      case 'delivered':
        return {'label': 'مكتمل', 'color': AppTheme.successColor, 'icon': Icons.check_circle_rounded};
      default:
        return {'label': status, 'color': Colors.grey, 'icon': Icons.help_outline_rounded};
    }
  }
}
