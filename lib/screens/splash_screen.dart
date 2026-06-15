// ============================================================
// شاشة السبلاش (Splash Screen) - شاشة البداية للتطبيق
// تُعرض عند تشغيل التطبيق مع تأثير ظهور الشعار
// تتحقق من حالة تسجيل دخول المستخدم وتوجهه للشاشة المناسبة
// ============================================================

import 'package:flutter/material.dart';                                         // مكتبة Flutter الأساسية
import 'package:mahmoud_delivery/theme/app_theme.dart';                         // ألوان وثيم التطبيق
import 'package:mahmoud_delivery/screens/onboarding_screen.dart';               // شاشة تعريف التطبيق للمستخدم الجديد
import 'package:mahmoud_delivery/models/app_models.dart';                       // نماذج البيانات (UserRole)
import 'package:mahmoud_delivery/models/database_helper.dart';                  // قاعدة البيانات المحلية SQLite
import 'package:mahmoud_delivery/screens/home_screen.dart';                     // الشاشة الرئيسية للعميل
import 'package:mahmoud_delivery/screens/admin_dashboard.dart';                 // لوحة تحكم المدير
import 'package:mahmoud_delivery/screens/driver_dashboard_screen.dart';         // لوحة تحكم السائق
import 'package:shared_preferences/shared_preferences.dart';                    // التخزين المحلي البسيط (مفاتيح/قيم)
import 'package:mahmoud_delivery/screens/login_screen.dart';                    // شاشة تسجيل الدخول

/// شاشة البداية للتطبيق
/// تُطبّق SingleTickerProviderStateMixin لدعم الرسوم المتحركة
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController; // متحكم الرسوم المتحركة
  late Animation<double> _fadeAnimation;          // رسوم متحركة للظهور التدريجي
  late Animation<double> _scaleAnimation;         // رسوم متحركة للتكبير

  @override
  void initState() {
    super.initState();

    // إعداد متحكم الرسوم المتحركة - مدة 2 ثانية
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    // رسوم ظهور تدريجي من شفاف (0) إلى معتم (1)
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    // رسوم تكبير مرن من 50% إلى 100% مع تأثير ارتداد
    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticOut),
    );

    _animationController.forward(); // تشغيل الرسوم المتحركة

    // بعد 3 ثوانٍ: التحقق من الجلسة والتوجيه للشاشة المناسبة
    Future.delayed(const Duration(seconds: 3), () async {
      if (!mounted) return;

      try {
        final dbHelper = DatabaseHelper();
        final profile = await dbHelper.getUserProfile(); // جلب بيانات الجلسة المحفوظة

        if (!mounted) return;

        // التحقق من وجود مستخدم مسجل دخوله مسبقاً
        if (profile != null && profile['uid'] != null && profile['uid'].toString().isNotEmpty) {
          final String uid = profile['uid'].toString();
          final user = await dbHelper.getUserById(uid); // جلب بيانات المستخدم الكاملة

          if (!mounted) return;

          if (user != null) {
            Widget destination;
            // توجيه المستخدم بناءً على دوره
            if (user.role == UserRole.admin) {
              destination = const AdminDashboard();        // المدير → لوحة الإدارة
            } else if (user.role == UserRole.driver) {
              destination = const DriverDashboardScreen(); // السائق → لوحة السائق
            } else {
              destination = const HomeScreen();            // العميل → الصفحة الرئيسية
            }

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => destination),
            );
            return;
          }
        }
      } catch (e) {
        debugPrint('Error checking login state: $e');
      }

      // لا يوجد مستخدم مسجل دخوله - التحقق من الـ Onboarding
      if (!mounted) return;
      final prefs = await SharedPreferences.getInstance();
      final seenOnboarding = prefs.getBool('seen_onboarding') ?? false;

      if (!mounted) return;
      if (seenOnboarding) {
        // سبق ومرّ بالـ onboarding → شاشة تسجيل الدخول
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      } else {
        // أول مرة يفتح التطبيق → شاشة تعريف التطبيق
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const OnboardingScreen()),
        );
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose(); // تحرير موارد الرسوم المتحركة
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // خلفية بيضاء تتناسب مع شعار التطبيق
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation, // تطبيق تأثير الظهور التدريجي
          child: ScaleTransition(
            scale: _scaleAnimation, // تطبيق تأثير التكبير المرن
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // شعار التطبيق
                Image.asset(
                  'assets/images/logo.png',
                  width: 250,
                  height: 250,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 20),
                // مؤشر تحميل دائري بلون التطبيق الأساسي
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
