import 'package:flutter/material.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/screens/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdminUsersTab extends StatelessWidget {
  final List<AppUser> users;
  final DatabaseHelper dbHelper;
  final Future<void> Function() onRefresh;
  final void Function(String msg, {bool isError}) showSnack;

  const AdminUsersTab({
    super.key,
    required this.users,
    required this.dbHelper,
    required this.onRefresh,
    required this.showSnack,
  });

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          ShaderMask(
            shaderCallback: (b) => AppTheme.primaryGradient().createShader(b),
            child: const Icon(Icons.people_alt_rounded, size: 64, color: Colors.white),
          ),
          const SizedBox(height: 16),
          const Text('لا يوجد مستخدمون في النظام',
              style: TextStyle(color: AppTheme.subTextColor, fontSize: 15)),
        ]),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      physics: const BouncingScrollPhysics(),
      itemCount: users.length,
      itemBuilder: (context, index) => _userCard(context, users[index]),
    );
  }

  Widget _userCard(BuildContext context, AppUser user) {
    final roleInfo = _getRoleInfo(user.role.name);
    final initials = user.fullName.isNotEmpty
        ? user.fullName.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join()
        : 'U';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                gradient: roleInfo['gradient'] as LinearGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(initials,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(user.fullName,
                  style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 15)),
              Text(user.email, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
              if (user.phone.isNotEmpty)
                Text(user.phone, style: const TextStyle(color: Colors.grey, fontSize: 11)),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: (roleInfo['color'] as Color).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: (roleInfo['color'] as Color).withValues(alpha: 0.4)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(roleInfo['icon'] as IconData, color: roleInfo['color'] as Color, size: 12),
                const SizedBox(width: 4),
                Text(roleInfo['label'] as String,
                    style: TextStyle(color: roleInfo['color'] as Color, fontSize: 11, fontWeight: FontWeight.bold)),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          Divider(color: Theme.of(context).dividerColor, height: 0),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: PopupMenuButton<String>(
                color: Theme.of(context).cardColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onSelected: (newRole) async {
                  await dbHelper.updateUserRole(user.id, newRole);
                  onRefresh();
                  showSnack('تم تغيير الدور بنجاح');
                },
                itemBuilder: (_) => [
                  _popupItem(context, 'customer', 'عميل', Icons.person_rounded, AppTheme.successColor),
                  _popupItem(context, 'admin', 'مدير', Icons.admin_panel_settings_rounded, AppTheme.dangerColor),
                  _popupItem(context, 'driver', 'سائق', Icons.delivery_dining_rounded, AppTheme.accentColor),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.3)),
                  ),
                  child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.manage_accounts_rounded, color: AppTheme.primaryColor, size: 16),
                    SizedBox(width: 6),
                    Text('تغيير الدور',
                        style: TextStyle(color: AppTheme.primaryColor, fontSize: 12, fontWeight: FontWeight.bold)),
                    SizedBox(width: 4),
                    Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.primaryColor, size: 16),
                  ]),
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () => _confirmDeleteUser(context, user),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                decoration: BoxDecoration(
                  color: AppTheme.dangerColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.dangerColor.withValues(alpha: 0.3)),
                ),
                child: const Row(children: [
                  Icon(Icons.delete_outline_rounded, color: AppTheme.dangerColor, size: 16),
                  SizedBox(width: 6),
                  Text('حذف', style: TextStyle(color: AppTheme.dangerColor, fontSize: 12, fontWeight: FontWeight.bold)),
                ]),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  PopupMenuItem<String> _popupItem(BuildContext context, String value, String label, IconData icon, Color color) {
    return PopupMenuItem(
      value: value,
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!)),
      ]),
    );
  }

  void _confirmDeleteUser(BuildContext context, AppUser user) {
    showDialog(
      context: context,
      builder: (_) => _buildDialog(
        context: context,
        icon: Icons.person_remove_rounded,
        iconColor: AppTheme.dangerColor,
        title: 'حذف المستخدم',
        content: 'هل أنت متأكد من حذف "${user.fullName}"?\nلا يمكن التراجع عن هذا الإجراء.',
        confirmLabel: 'حذف',
        confirmColor: AppTheme.dangerColor,
        onConfirm: () async {
          await dbHelper.deleteUser(user.id);
          onRefresh();
          showSnack('تم حذف المستخدم بنجاح');
        },
      ),
    );
  }

  Widget _buildDialog({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String content,
    required String confirmLabel,
    required Color confirmColor,
    required VoidCallback onConfirm,
  }) {
    return Dialog(
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: iconColor.withValues(alpha: 0.15), shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 32),
          ),
          const SizedBox(height: 16),
          Text(title, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(content, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 14)),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: const Center(child: Text('إلغاء', style: TextStyle(color: AppTheme.subTextColor, fontWeight: FontWeight.bold))),
              ),
            )),
            const SizedBox(width: 12),
            Expanded(child: GestureDetector(
              onTap: () { Navigator.pop(context); onConfirm(); },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(color: confirmColor, borderRadius: BorderRadius.circular(12)),
                child: Center(child: Text(confirmLabel, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              ),
            )),
          ]),
        ]),
      ),
    );
  }

  Map<String, dynamic> _getRoleInfo(String role) {
    switch (role) {
      case 'admin':
        return {'label': 'مدير', 'color': AppTheme.dangerColor, 'icon': Icons.admin_panel_settings_rounded, 'gradient': AppTheme.dangerGradient()};
      case 'driver':
        return {'label': 'سائق', 'color': AppTheme.accentColor, 'icon': Icons.delivery_dining_rounded, 'gradient': AppTheme.primaryGradient()};
      default:
        return {'label': 'عميل', 'color': AppTheme.successColor, 'icon': Icons.person_rounded, 'gradient': AppTheme.successGradient()};
    }
  }
}

// ─────────────────────────────────────────────────────────────────
// SETTINGS TAB
// ─────────────────────────────────────────────────────────────────
class AdminSettingsTab extends StatefulWidget {
  final DatabaseHelper dbHelper;
  final Future<void> Function() onRefresh;
  final void Function(String msg, {bool isError}) showSnack;

  const AdminSettingsTab({
    super.key,
    required this.dbHelper,
    required this.onRefresh,
    required this.showSnack,
  });

  @override
  State<AdminSettingsTab> createState() => _AdminSettingsTabState();
}

class _AdminSettingsTabState extends State<AdminSettingsTab> {
  bool _notificationsEnabled = true;
  bool _autoAcceptOrders = false;
  bool _maintenanceMode = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationsEnabled = prefs.getBool('admin_notifications') ?? true;
      _autoAcceptOrders = prefs.getBool('admin_auto_accept') ?? false;
      _maintenanceMode = prefs.getBool('admin_maintenance') ?? false;
    });
  }

  Future<void> _saveSetting(String key, bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, val);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
      physics: const BouncingScrollPhysics(),
      children: [
        _sectionHeader(context, '👤 معلومات الحساب'),
        const SizedBox(height: 12),
        _glassCard(
          context: context,
          gradient: AppTheme.primaryGradient(),
          child: const Row(children: [
            Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 32),
            SizedBox(width: 16),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('مدير محمود', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              Text('admin@mahmoud.com', style: TextStyle(color: Colors.white70, fontSize: 13)),
              SizedBox(height: 4),
              Text('صلاحيات كاملة', style: TextStyle(color: Colors.white60, fontSize: 12)),
            ]),
          ]),
        ),
        const SizedBox(height: 20),
        _sectionHeader(context, '📱 معلومات التطبيق'),
        const SizedBox(height: 12),
        _glassCard(
          context: context,
          child: Column(children: [
            _infoRow(context, Icons.apps_rounded, 'اسم التطبيق', 'محمود للتوصيل'),
            Divider(color: Theme.of(context).dividerColor, height: 24),
            _infoRow(context, Icons.tag_rounded, 'الإصدار', 'v2.1.0 Premium'),
            Divider(color: Theme.of(context).dividerColor, height: 24),
            _infoRow(context, Icons.storage_rounded, 'قاعدة البيانات', 'SQLite محلية'),
            Divider(color: Theme.of(context).dividerColor, height: 24),
            _infoRow(context, Icons.translate_rounded, 'اللغة', 'العربية'),
          ]),
        ),
        const SizedBox(height: 20),
        _sectionHeader(context, '⚙️ الإعدادات العامة'),
        const SizedBox(height: 12),
        _glassCard(
          context: context,
          child: Column(children: [
            _switchRow(context, Icons.notifications_active_rounded, 'تفعيل الإشعارات', 'إرسال واستقبال إشعارات النظام', _notificationsEnabled, (v) {
              setState(() => _notificationsEnabled = v);
              _saveSetting('admin_notifications', v);
            }),
            Divider(color: Theme.of(context).dividerColor, height: 24),
            _switchRow(context, Icons.check_circle_outline_rounded, 'القبول التلقائي للطلبات', 'قبول الطلبات الجديدة مباشرة دون مراجعة', _autoAcceptOrders, (v) {
              setState(() => _autoAcceptOrders = v);
              _saveSetting('admin_auto_accept', v);
            }),
            Divider(color: Theme.of(context).dividerColor, height: 24),
            _switchRow(context, Icons.build_circle_outlined, 'وضع الصيانة', 'إيقاف استقبال الطلبات مؤقتاً', _maintenanceMode, (v) {
              setState(() => _maintenanceMode = v);
              _saveSetting('admin_maintenance', v);
            }),
          ]),
        ),
        const SizedBox(height: 20),
        _sectionHeader(context, '⚠️ منطقة الخطر'),
        const SizedBox(height: 12),
        _dangerCard(
          context: context,
          icon: Icons.delete_sweep_rounded,
          title: 'حذف جميع الطلبات',
          subtitle: 'حذف سجل الطلبات كاملاً بشكل نهائي',
          onTap: () => showDialog(
            context: context,
            builder: (_) => _buildDialog(
              context: context,
              icon: Icons.warning_amber_rounded,
              iconColor: AppTheme.dangerColor,
              title: 'تحذير!',
              content: 'سيتم حذف جميع الطلبات بشكل نهائي.\nهذا الإجراء لا يمكن التراجع عنه.',
              confirmLabel: 'حذف الكل',
              confirmColor: AppTheme.dangerColor,
              onConfirm: () async {
                await widget.dbHelper.deleteAllOrders();
                widget.onRefresh();
                widget.showSnack('تم حذف جميع الطلبات');
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        _dangerCard(
          context: context,
          icon: Icons.logout_rounded,
          title: 'تسجيل الخروج',
          subtitle: 'الخروج من لوحة تحكم المدير',
          onTap: () => showDialog(
            context: context,
            builder: (_) => _buildDialog(
              context: context,
              icon: Icons.logout_rounded,
              iconColor: AppTheme.warningColor,
              title: 'تسجيل الخروج',
              content: 'هل تريد الخروج من لوحة التحكم؟',
              confirmLabel: 'خروج',
              confirmColor: AppTheme.warningColor,
              onConfirm: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _infoRow(BuildContext context, IconData icon, String label, String value) {
    return Row(children: [
      Icon(icon, color: AppTheme.primaryColor, size: 18),
      const SizedBox(width: 12),
      Text(label, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 13)),
      const Spacer(),
      Text(value, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 13, fontWeight: FontWeight.w600)),
    ]);
  }

  Widget _switchRow(BuildContext context, IconData icon, String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return Row(children: [
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: AppTheme.primaryColor, size: 20),
      ),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 14)),
        Text(subtitle, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
      ])),
      Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: AppTheme.primaryColor,
      ),
    ]);
  }

  Widget _dangerCard({required BuildContext context, required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.dangerColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.dangerColor.withValues(alpha: 0.3)),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppTheme.dangerColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: AppTheme.dangerColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: AppTheme.dangerColor, fontWeight: FontWeight.bold, fontSize: 14)),
            Text(subtitle, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
          ])),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.dangerColor),
        ]),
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
        boxShadow: gradient != null ? [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))] : null,
      ),
      child: child,
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Row(children: [
      Container(width: 4, height: 20, decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 10),
      Text(title, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 16, fontWeight: FontWeight.bold)),
    ]);
  }

  Widget _buildDialog({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String content,
    required String confirmLabel,
    required Color confirmColor,
    required VoidCallback onConfirm,
  }) {
    return Dialog(
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Theme.of(context).dividerColor)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: iconColor.withValues(alpha: 0.15), shape: BoxShape.circle), child: Icon(icon, color: iconColor, size: 32)),
          const SizedBox(height: 16),
          Text(title, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(content, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 14)),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: Theme.of(context).dividerColor)),
                child: const Center(child: Text('إلغاء', style: TextStyle(color: AppTheme.subTextColor, fontWeight: FontWeight.bold)))),
            )),
            const SizedBox(width: 12),
            Expanded(child: GestureDetector(
              onTap: () { Navigator.pop(context); onConfirm(); },
              child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: confirmColor, borderRadius: BorderRadius.circular(12)),
                child: Center(child: Text(confirmLabel, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
            )),
          ]),
        ]),
      ),
    );
  }
}
