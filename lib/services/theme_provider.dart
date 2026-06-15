// ============================================================
// مزود الثيم (ThemeProvider)
// يدير وضع العرض (فاتح/داكن/تلقائي) ويحفظه في التخزين المحلي
// يتزامن مع إعدادات نظام التشغيل افتراضياً
// ============================================================

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// مزود حالة الثيم في التطبيق
/// يدعم ثلاثة أوضاع: فاتح (Light)، داكن (Dark)، أو تلقائي (System)
class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system; // الافتراضي: يتبع إعدادات الجهاز

  /// وضع الثيم الحالي
  ThemeMode get themeMode => _themeMode;

  /// عند إنشاء المزود، يتم تحميل وضع الثيم المحفوظ مسبقاً
  ThemeProvider() {
    _loadTheme();
  }

  /// تحميل وضع الثيم من التخزين المحلي
  /// إذا لم يكن هناك اختيار محفوظ، يستخدم وضع النظام (system)
  void _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('isDark'); // القيمة: true=داكن، false=فاتح، null=تلقائي
    if (isDark == null) {
      _themeMode = ThemeMode.system;  // لا يوجد تفضيل محفوظ - يتبع النظام
    } else {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    }
    notifyListeners();
  }

  /// تبديل وضع الثيم وحفظه دائمياً
  /// [isDark] = true للوضع الداكن، false للوضع الفاتح
  void toggleTheme(bool isDark) async {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners(); // تحديث الواجهة فوراً

    // حفظ الاختيار للاسترجاع عند إعادة فتح التطبيق
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDark', isDark);
  }
}
