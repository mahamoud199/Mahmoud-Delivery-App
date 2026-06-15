import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/screens/address_selection_screen.dart';
import 'package:mahmoud_delivery/screens/orders_history_screen.dart';
import 'package:mahmoud_delivery/screens/login_screen.dart';
import 'package:mahmoud_delivery/screens/favorites_screen.dart';
import 'package:mahmoud_delivery/screens/settings_screen.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/screens/wallet_screen.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';

/// توليد رابط صورة ديناميكية من DiceBear Avatars API
String _diceBearUrl(String seed) {
  final encoded = Uri.encodeComponent(seed.trim().isEmpty ? 'user' : seed.trim());
  return 'https://api.dicebear.com/7.x/avataaars/png?seed=$encoded&backgroundColor=b6e3f4,c0aede,d1d4f9';
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _dbHelper = DatabaseHelper();
  Map<String, dynamic>? _userProfile;
  AppUser? _appUser;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await _dbHelper.getUserProfile();
    if (profile != null) {
      final appUser = await _dbHelper.getUserById(profile['uid']);
      setState(() {
        _userProfile = profile;
        _appUser = appUser;
      });
    } else {
      setState(() {
        _userProfile = null;
        _appUser = null;
      });
    }
  }

  void _showPersonalInfoDialog() {
    final nameController = TextEditingController(text: _userProfile?['name'] ?? '');
    final phoneController = TextEditingController(text: _userProfile?['phone'] ?? '');
    final emailController = TextEditingController(text: _userProfile?['email'] ?? '');

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
        title: const Text('المعلومات الشخصية', textAlign: TextAlign.center),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // صورة ديناميكية من DiceBear
              // صورة المستخدم القابلة للتعديل
              GestureDetector(
                onTap: () async {
                  final picker = ImagePicker();
                  final XFile? image = await picker.pickImage(source: ImageSource.gallery);
                  if (image != null) {
                    setDialogState(() {
                      _userProfile ??= {};
                      _userProfile!['image_path'] = image.path;
                    });
                  }
                },
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                  backgroundImage: _userProfile?['image_path'] != null
                      ? FileImage(File(_userProfile!['image_path'])) as ImageProvider
                      : null,
                  child: _userProfile?['image_path'] == null
                      ? ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: _diceBearUrl(nameController.text),
                            width: 80, height: 80,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => const CircularProgressIndicator(strokeWidth: 2),
                            errorWidget: (_, __, ___) => const Icon(Icons.person, size: 40, color: AppTheme.primaryColor),
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'الاسم الكامل',
                  prefixIcon: const Icon(Icons.person_outline),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: 'البريد الإلكتروني',
                  prefixIcon: const Icon(Icons.email_outlined),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: 'رقم الهاتف',
                  prefixIcon: const Icon(Icons.phone_outlined),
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
              // FIX: Capture messenger before async gap to avoid BuildContext-across-async-gap warning
              final messenger = ScaffoldMessenger.of(context);
              final navigator = Navigator.of(context);
              await _dbHelper.saveUserProfile({
                'uid': _userProfile?['uid'] ?? _appUser?.id ?? 'local_user',
                'name': nameController.text.trim(),
                'email': emailController.text.trim(),
                'phone': phoneController.text.trim(),
                if (_userProfile?['image_path'] != null)
                  'image_path': _userProfile!['image_path'],
              });
              if (mounted) {
                navigator.pop();
                _loadProfile();
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('تم تحديث المعلومات الشخصية ✓'),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
              }
            },
            child: const Text('حفظ'),
          ),
        ],
        );        // إغلاق AlertDialog
        },        // إغلاق StatefulBuilder builder block
      ),          // إغلاق StatefulBuilder
    );            // إغلاق showDialog
  }

  // FIX: Removed dead _showPaymentMethodsDialog + _buildPaymentCard methods.
  // Payment management is handled exclusively by WalletScreen — these were never wired to any button.

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('المساعدة والدعم', textAlign: TextAlign.center),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHelpItem(Icons.chat_bubble_outline, 'تحدث مع الدعم الفني', 'متاح 24/7'),
            const SizedBox(height: 10),
            _buildHelpItem(Icons.phone_outlined, 'اتصل بنا', '920-123-456'),
            const SizedBox(height: 10),
            _buildHelpItem(Icons.email_outlined, 'أرسل بريداً إلكترونياً', 'support@mahmoud.com'),
            const SizedBox(height: 10),
            _buildHelpItem(Icons.help_outline, 'الأسئلة الشائعة', 'اعثر على إجابات سريعة'),
            const SizedBox(height: 10),
            _buildHelpItem(Icons.star_outline, 'قيّم التطبيق', 'ساعدنا في التحسين'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpItem(IconData icon, String title, String subtitle) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: AppTheme.primaryColor, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: Text(subtitle, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 12, color: AppTheme.subTextColor),
      onTap: () {},
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayName = _userProfile?['name'] ?? 'مستخدم محمود';
    final email = _userProfile?['email'] ?? 'لا يوجد بريد إلكتروني';
    final phone = _userProfile?['phone'] ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('حسابي'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primaryColor, AppTheme.primaryColor.withValues(alpha: 0.7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  // أفاتار ديناميكي من DiceBear
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: Colors.white24,
                    backgroundImage: _userProfile?['image_path'] != null
                        ? FileImage(File(_userProfile!['image_path'])) as ImageProvider
                        : null,
                    child: _userProfile?['image_path'] == null
                        ? ClipOval(
                            child: CachedNetworkImage(
                              imageUrl: _diceBearUrl(displayName),
                              width: 72, height: 72,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => const Icon(Icons.person, size: 36, color: Colors.white),
                              errorWidget: (_, __, ___) => const Icon(Icons.person, size: 36, color: Colors.white),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(email, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        if (phone.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(phone, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Profile Options
            _buildProfileOption(context, Icons.person_outline, 'المعلومات الشخصية', _showPersonalInfoDialog),
            _buildProfileOption(
              context, 
              Icons.account_balance_wallet_outlined, 
              'المحفظة ونقاط الولاء (${_appUser?.walletBalance.toStringAsFixed(2) ?? "0.00"} ج.س)', 
              () {
                final userToPass = _appUser ?? AppUser(
                  id: _userProfile?['uid'] ?? 'guest',
                  fullName: displayName,
                  email: email,
                  phone: phone,
                  role: UserRole.customer,
                  walletBalance: 0.0,
                  loyaltyPoints: 0,
                );
                Navigator.push(context, MaterialPageRoute(builder: (context) => WalletScreen(user: userToPass))).then((_) => _loadProfile());
              }
            ),
            _buildProfileOption(context, Icons.location_on_outlined, 'العناوين المحفوظة', () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const AddressSelectionScreen()));
            }),
            _buildProfileOption(context, Icons.payment_outlined, 'وسائل الدفع', () {
              final userToPass = _appUser ?? AppUser(
                id: _userProfile?['uid'] ?? 'guest',
                fullName: displayName,
                email: email,
                phone: phone,
                role: UserRole.customer,
                walletBalance: 0.0,
                loyaltyPoints: 0,
              );
              Navigator.push(context, MaterialPageRoute(builder: (context) => WalletScreen(user: userToPass))).then((_) => _loadProfile());
            }),
            _buildProfileOption(context, Icons.receipt_long_outlined, 'سجل الطلبات', () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const OrdersHistoryScreen()));
            }),
            _buildProfileOption(context, Icons.favorite_border, 'المفضلة', () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const FavoritesScreen()));
            }),
            _buildProfileOption(context, Icons.settings_outlined, 'الإعدادات', () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsScreen()));
            }),
            _buildProfileOption(context, Icons.help_outline, 'المساعدة والدعم', _showHelpDialog),
            const Divider(height: 40),
            _buildProfileOption(context, Icons.logout, 'تسجيل الخروج', () async {
              await _dbHelper.saveUserProfile({'uid': '', 'name': '', 'email': '', 'phone': ''});
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            }, isLogout: true),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileOption(BuildContext context, IconData icon, String title, VoidCallback onTap, {bool isLogout = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.5)),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isLogout ? Colors.red.withValues(alpha: 0.1) : AppTheme.primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: isLogout ? Colors.red : AppTheme.primaryColor, size: 22),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isLogout ? Colors.red : null,
            fontWeight: isLogout ? FontWeight.bold : FontWeight.w500,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: 14,
          color: isLogout ? Colors.red.withValues(alpha: 0.5) : Colors.grey,
        ),
      ),
    );
  }
}

