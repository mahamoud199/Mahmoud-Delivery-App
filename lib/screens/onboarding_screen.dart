// ============================================================
// شاشة تعريف التطبيق للمستخدم الجديد (Onboarding Screen)
// تعرض 3 شرائح تشرح مميزات التطبيق الرئيسية
// تُعرض مرة واحدة فقط عند أول تشغيل للتطبيق
// ============================================================

import 'package:flutter/material.dart';                      // مكتبة Flutter الأساسية لبناء الواجهات
import 'package:mahmoud_delivery/theme/app_theme.dart';      // ألوان وثيم التطبيق
import 'package:mahmoud_delivery/screens/login_screen.dart'; // شاشة تسجيل الدخول (الوجهة النهائية)
import 'package:shared_preferences/shared_preferences.dart'; // التخزين المحلي لحفظ حالة "شاهد الـ onboarding"

/// شاشة تعريف التطبيق - تُعرض للمستخدم عند تثبيت التطبيق لأول مرة
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController(); // متحكم التنقل بين الشرائح
  int _currentPage = 0; // رقم الشريحة الحالية

  /// بيانات شرائح التعريف - كل شريحة تحتوي على عنوان ووصف وأيقونة
  final List<Map<String, String>> _onboardingData = [
    {
      'title': 'سرعة فائقة',
      'description': 'نصل إليك في أسرع وقت ممكن مع فريق توصيل محترف.',
      'icon': 'speed',
    },
    {
      'title': 'سهولة الطلب',
      'description': 'اطلب كل ما تحتاجه بضغطة زر واحدة من خلال تطبيقنا.',
      'icon': 'touch_app',
    },
    {
      'title': 'تنوع الخدمات',
      'description': 'مطاعم، بقالة، صيدلية، وأكثر من ذلك بكثير في مكان واحد.',
      'icon': 'category',
    },
  ];

  /// الانتقال لشاشة تسجيل الدخول بعد اكتمال الـ Onboarding
  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seen_onboarding', true);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ── منطقة الشرائح القابلة للتمرير ──
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index; // تحديث رقم الشريحة الحالية
                  });
                },
                itemCount: _onboardingData.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.all(40.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // أيقونة الشريحة الكبيرة بلون التطبيق
                        Icon(
                          _getIcon(index),
                          size: 150,
                          color: AppTheme.primaryColor,
                        ),
                        const SizedBox(height: 40),
                        // عنوان الشريحة
                        Text(
                          _onboardingData[index]['title']!,
                          style: Theme.of(context).textTheme.displayLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        // وصف الشريحة
                        Text(
                          _onboardingData[index]['description']!,
                          style: Theme.of(context).textTheme.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            // ── شريط التنقل السفلي: نقاط التقدم وزر التالي/ابدأ ──
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // نقاط تقدم Dots Indicator - توضح الشريحة الحالية
                  Row(
                    children: List.generate(
                      _onboardingData.length,
                      (index) => Container(
                        margin: const EdgeInsets.only(right: 5),
                        height: 10,
                        // الشريحة الحالية أعرض من الأخريات
                        width: _currentPage == index ? 20 : 10,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? AppTheme.primaryColor // لون نشط
                              : Colors.grey,          // لون غير نشط
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                  ),
                  // زر التالي (في الشرائح الأولى) أو ابدأ الآن (في الأخيرة)
                  ElevatedButton(
                    onPressed: () async {
                      if (_currentPage == _onboardingData.length - 1) {
                        // آخر شريحة: حفظ الحالة والانتقال لتسجيل الدخول
                        await _completeOnboarding();
                      } else {
                        // الانتقال للشريحة التالية بحركة سلسة
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeIn,
                        );
                      }
                    },
                    child: Text(_currentPage == _onboardingData.length - 1
                        ? 'ابدأ الآن'  // الشريحة الأخيرة
                        : 'التالي'),    // باقي الشرائح
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// إرجاع الأيقونة المناسبة لكل شريحة بناءً على رقمها
  IconData _getIcon(int index) {
    switch (index) {
      case 0: return Icons.speed;           // سرعة التوصيل
      case 1: return Icons.touch_app;       // سهولة الطلب
      case 2: return Icons.category;        // تنوع الخدمات
      default: return Icons.delivery_dining; // أيقونة افتراضية
    }
  }
}
