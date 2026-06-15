import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/services/language_provider.dart';
import 'package:mahmoud_delivery/services/theme_provider.dart';

import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/screens/login_screen.dart';
import 'package:mahmoud_delivery/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mahmoud_delivery/screens/algorithm_comparison_screen.dart';
import 'package:mahmoud_delivery/screens/sus_study_screen.dart';
import 'package:mahmoud_delivery/screens/route_optimization_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {

  bool _pushNotifications = true;
  bool _emailNotifications = false;
  bool _biometricEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _pushNotifications = prefs.getBool('push_notifications') ?? true;
      _emailNotifications = prefs.getBool('email_notifications') ?? false;
      _biometricEnabled = prefs.getBool('biometric_enabled') ?? false;
    });
  }

  Future<void> _saveSetting(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final loc = AppLocalizations.of(context);

    final isDark = themeProvider.themeMode == ThemeMode.dark ||
        (themeProvider.themeMode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(loc?.settings ?? 'الإعدادات'),
        centerTitle: true,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        physics: const BouncingScrollPhysics(),
        children: [
          _buildSectionHeader(loc?.appTitle ?? 'تفضيلات التطبيق'),
          
          // Theme Toggle
          _buildSwitchTile(
            icon: Icons.dark_mode_rounded,
            title: loc?.darkMode ?? 'الوضع الليلي',
            subtitle: '',
            value: isDark,
            onChanged: (val) => themeProvider.toggleTheme(val),
          ),
          
          // Language Selector
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.language_rounded, color: AppTheme.primaryColor),
            ),
            title: Text(loc?.language ?? 'لغة التطبيق', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(langProvider.locale.languageCode == 'ar' ? (loc?.arabic ?? 'العربية') : (loc?.english ?? 'English')),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            onTap: () {
              _showLanguageDialog(context, langProvider, loc);
            },
          ),
          
          const Divider(height: 32),
          _buildSectionHeader(loc?.notifications ?? 'الإشعارات'),
          
          _buildSwitchTile(
            icon: Icons.notifications_active_rounded,
            title: loc?.notifications ?? 'إشعارات التطبيق (Push Notifications)',
            subtitle: '',
            value: _pushNotifications,
            onChanged: (val) {
              setState(() => _pushNotifications = val);
              _saveSetting('push_notifications', val);
            },
          ),
          
          _buildSwitchTile(
            icon: Icons.email_rounded,
            title: loc?.email ?? 'إشعارات البريد الإلكتروني',
            subtitle: '',
            value: _emailNotifications,
            onChanged: (val) {
              setState(() => _emailNotifications = val);
              _saveSetting('email_notifications', val);
            },
          ),

          const Divider(height: 32),
          _buildSectionHeader(loc?.personalInfo ?? 'الأمان والحساب'),
          
          _buildSwitchTile(
            icon: Icons.fingerprint_rounded,
            title: 'Biometric Login',
            subtitle: '',
            value: _biometricEnabled,
            onChanged: (val) {
              setState(() => _biometricEnabled = val);
              _saveSetting('biometric_enabled', val);
            },
          ),

          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock_reset_rounded, color: AppTheme.primaryColor),
            ),
            title: Text(loc?.password ?? 'تغيير كلمة المرور', style: const TextStyle(fontWeight: FontWeight.bold)),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            onTap: () {
              _showChangePasswordDialog(context);
            },
          ),


          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.security_rounded, color: AppTheme.primaryColor),
            ),
            title: const Text('تحديث سؤال الأمان', style: TextStyle(fontWeight: FontWeight.bold)),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            onTap: () {
              _showSecurityQuestionDialog(context);
            },
          ),

          const Divider(height: 32),
          _buildSectionHeader('🔬 أدوات البحث الأكاديمي'),
          _buildNavTile(Icons.science_rounded, 'مقارنة خوارزميات TSP', 'تحليل 4 خوارزميات بمعايير أكاديمية', AppTheme.accentColor,
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AlgorithmComparisonScreen()))),
          _buildNavTile(Icons.people_alt_rounded, 'دراسة SUS — قابلية الاستخدام', 'استبيان 10 أسئلة — معيار عالمي', Colors.teal,
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SusStudyScreen()))),
          _buildNavTile(Icons.alt_route_rounded, 'تحسين مسارات التوصيل', 'خوارزمية Nearest Neighbor TSP', Colors.deepOrange,
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RouteOptimizationScreen()))),
          const Divider(height: 32),
          _buildSectionHeader(loc?.helpSupport ?? 'حول التطبيق'),
          _buildActionTile(Icons.info_outline_rounded, 'عن وصّل v2.1.0'),
          
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ElevatedButton.icon(
              onPressed: () => _confirmLogout(context, loc),
              icon: const Icon(Icons.logout_rounded, color: Colors.white),
              label: Text(loc?.logout ?? 'تسجيل الخروج', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.dangerColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 32),
          const Center(
            child: Text(
              'v2.1.0 Premium',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: AppTheme.primaryColor,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppTheme.primaryColor,
      secondary: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppTheme.primaryColor),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.subTextColor)),
    );
  }

  Widget _buildActionTile(IconData icon, String title) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.grey[700]),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey),
      onTap: () {},
    );
  }

  Widget _buildNavTile(IconData icon, String title, String subtitle, Color color, VoidCallback onTap) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
        child: Icon(icon, color: color),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: AppTheme.subTextColor)),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey),
      onTap: onTap,
    );
  }

  void _showLanguageDialog(BuildContext context, LanguageProvider langProvider, AppLocalizations? loc) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(loc?.language ?? 'اختر لغة التطبيق', textAlign: TextAlign.center),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(loc?.arabic ?? 'العربية', textAlign: TextAlign.center),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              tileColor: langProvider.locale.languageCode == 'ar' ? AppTheme.primaryColor.withValues(alpha: 0.1) : null,
              onTap: () {
                langProvider.setLanguage('ar');
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              title: Text(loc?.english ?? 'English', textAlign: TextAlign.center),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              tileColor: langProvider.locale.languageCode == 'en' ? AppTheme.primaryColor.withValues(alpha: 0.1) : null,
              onTap: () {
                langProvider.setLanguage('en');
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context) {
    final emailController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final dbHelper = DatabaseHelper();
    bool isObscure1 = true;
    bool isObscure2 = true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('تغيير كلمة المرور', textAlign: TextAlign.center),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'البريد الإلكتروني',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPasswordController,
                  obscureText: isObscure1,
                  decoration: InputDecoration(
                    labelText: 'كلمة المرور الجديدة',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(isObscure1 ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setDialogState(() => isObscure1 = !isObscure1),
                    ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmPasswordController,
                  obscureText: isObscure2,
                  decoration: InputDecoration(
                    labelText: 'تأكيد كلمة المرور',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(isObscure2 ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setDialogState(() => isObscure2 = !isObscure2),
                    ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (emailController.text.isEmpty || newPasswordController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('الرجاء ملء جميع الحقول'), backgroundColor: AppTheme.dangerColor),
                  );
                  return;
                }
                if (newPasswordController.text != confirmPasswordController.text) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('كلمتا المرور غير متطابقتين'), backgroundColor: AppTheme.dangerColor),
                  );
                  return;
                }
                if (newPasswordController.text.length < 8) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('كلمة المرور يجب أن تكون 8 أحرف على الأقل'), backgroundColor: AppTheme.dangerColor),
                  );
                  return;
                }
                // Find user and update password
                final users = await dbHelper.getAllUsers();
                final user = users.where((u) => u.email == emailController.text.trim()).firstOrNull;
                if (user == null) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('البريد الإلكتروني غير موجود'), backgroundColor: AppTheme.dangerColor),
                    );
                  }
                  return;
                }
                await dbHelper.updateUserPassword(user.id, newPasswordController.text.trim());
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم تغيير كلمة المرور بنجاح ✓'), backgroundColor: AppTheme.successColor),
                  );
                }
              },
              child: const Text('تحديث'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSecurityQuestionDialog(BuildContext context) {
    final emailController = TextEditingController();
    final questionController = TextEditingController();
    final answerController = TextEditingController();
    final dbHelper = DatabaseHelper();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تحديث سؤال الأمان', textAlign: TextAlign.center),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailController,
                decoration: InputDecoration(
                  labelText: 'البريد الإلكتروني',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: questionController,
                decoration: InputDecoration(
                  labelText: 'السؤال الجديد',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: answerController,
                decoration: InputDecoration(
                  labelText: 'الإجابة الجديدة',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (emailController.text.isNotEmpty && questionController.text.isNotEmpty && answerController.text.isNotEmpty) {
                await dbHelper.updateSecurityQuestion(
                  emailController.text.trim(),
                  questionController.text.trim(),
                  answerController.text.trim(),
                );
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم تحديث سؤال الأمان بنجاح.')),
                  );
                }
              }
            },
            child: const Text('تحديث'),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context, AppLocalizations? loc) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(loc?.logout ?? 'تسجيل الخروج', textAlign: TextAlign.center),
        content: Text(loc?.logout ?? 'هل أنت متأكد أنك تريد تسجيل الخروج؟', textAlign: TextAlign.center),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.dangerColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              await DatabaseHelper().saveUserProfile({'uid': '', 'name': '', 'email': '', 'phone': ''});
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: Text(loc?.logout ?? 'خروج', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

