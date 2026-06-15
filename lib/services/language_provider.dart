// ============================================================
// مزود اللغة (LanguageProvider)
// يدير لغة التطبيق (عربي/إنجليزي) ويحفظها في التخزين المحلي
// اللغة الافتراضية: العربية
// ============================================================

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// مزود حالة اللغة في التطبيق
/// يدعم التبديل بين العربية والإنجليزية مع الحفظ الدائم
class LanguageProvider extends ChangeNotifier {
  Locale _locale = const Locale('ar'); // اللغة الافتراضية: العربية
  late SharedPreferences _prefs;       // مرجع التخزين المحلي

  /// اللغة الحالية للتطبيق
  Locale get locale => _locale;

  /// عند إنشاء المزود، يتم تحميل اللغة المحفوظة مسبقاً
  LanguageProvider() {
    _initializeLanguage();
  }

  /// تهيئة اللغة من التخزين المحلي
  /// إذا لم تكن هناك لغة محفوظة، يستخدم العربية كافتراضي
  Future<void> _initializeLanguage() async {
    _prefs = await SharedPreferences.getInstance();
    final savedLanguage = _prefs.getString('language_code') ?? 'ar'; // افتراضي: عربي
    _locale = Locale(savedLanguage);
    notifyListeners(); // إعلام الواجهة بتحميل اللغة
  }

  /// تغيير لغة التطبيق وحفظها دائمياً
  Future<void> setLanguage(String languageCode) async {
    _locale = Locale(languageCode);
    await _prefs.setString('language_code', languageCode); // حفظ الاختيار
    notifyListeners(); // تحديث كل الواجهة باللغة الجديدة
  }

  /// هل اللغة الحالية عربية؟
  bool get isArabic => _locale.languageCode == 'ar';

  /// هل اللغة الحالية إنجليزية؟
  bool get isEnglish => _locale.languageCode == 'en';
}
