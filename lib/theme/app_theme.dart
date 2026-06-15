// ============================================================
// ملف الثيم العام للتطبيق (AppTheme)
// يحتوي على جميع الألوان والأنماط والتصاميم المستخدمة في التطبيق
// يدعم وضعين: الفاتح (Light) والداكن (Dark)
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// كلاس الثيم الرئيسي للتطبيق
/// يوفر ألوان ثابتة وثيمات كاملة للوضع الفاتح والداكن
class AppTheme {
  // ── لوحة الألوان الأساسية - برتقالي/أحمر حيوي للتوصيل ──────────────
  static const Color primaryColor    = Color(0xFFFF5722); // اللون الأساسي (برتقالي)
  static const Color secondaryColor  = Color(0xFFE91E63); // اللون الثانوي (وردي)
  static const Color accentColor     = Color(0xFF4CAF50); // لون التمييز (أخضر)
  static const Color successColor    = Color(0xFF2ECC71); // لون النجاح
  static const Color warningColor    = Color(0xFFF39C12); // لون التحذير
  static const Color dangerColor     = Color(0xFFE74C3C); // لون الخطر
  static const Color backgroundColor = Color(0xFFF8F9FA); // لون خلفية التطبيق
  static const Color textColor       = Color(0xFF1A1A2E); // لون النص الرئيسي
  static const Color subTextColor    = Color(0xFF6B7280); // لون النص الثانوي

  // ── دوال مساعدة لإنشاء التدرجات اللونية ────────────────────────────

  /// تدرج لوني أساسي (برتقالي إلى وردي)
  static LinearGradient primaryGradient({AlignmentGeometry begin = Alignment.topLeft, AlignmentGeometry end = Alignment.bottomRight}) =>
      LinearGradient(colors: const [primaryColor, secondaryColor], begin: begin, end: end);

  /// تدرج لوني للنجاح (أخضر)
  static LinearGradient successGradient() =>
      const LinearGradient(colors: [Color(0xFF11998E), Color(0xFF38EF7D)], begin: Alignment.topLeft, end: Alignment.bottomRight);

  /// تدرج لوني للتحذير (برتقالي)
  static LinearGradient warningGradient() =>
      const LinearGradient(colors: [Color(0xFFF39C12), Color(0xFFFF5722)], begin: Alignment.topLeft, end: Alignment.bottomRight);

  /// تدرج لوني للخطر (أحمر)
  static LinearGradient dangerGradient() =>
      const LinearGradient(colors: [Color(0xFFE74C3C), Color(0xFFE91E63)], begin: Alignment.topLeft, end: Alignment.bottomRight);

  /// تدرج لوني أزرق/بنفسجي
  static LinearGradient blueGradient() =>
      const LinearGradient(colors: [Color(0xFF4776E6), Color(0xFF8E54E9)], begin: Alignment.topLeft, end: Alignment.bottomRight);

  /// التحقق مما إذا كان الوضع الحالي داكناً
  static bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  // ── الثيم الفاتح (Light Theme) ─────────────────────────────────────
  static ThemeData get lightTheme {
    final base = ThemeData(
      brightness: Brightness.light,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColor,     // خلفية الشاشات
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        secondary: secondaryColor,
        surface: Colors.white,
        error: dangerColor,
      ),
    );
    return base.copyWith(
      // نمط الخطوط باستخدام خط تجول العربي
      textTheme: GoogleFonts.tajawalTextTheme(base.textTheme).copyWith(
        displayLarge: GoogleFonts.tajawal(fontSize: 26, fontWeight: FontWeight.w800, color: textColor),   // عنوان كبير جداً
        headlineMedium: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.bold, color: textColor), // عنوان متوسط
        titleLarge: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),     // عنوان القسم
        bodyLarge: GoogleFonts.tajawal(fontSize: 15, color: textColor),                                   // نص أساسي
        bodyMedium: GoogleFonts.tajawal(fontSize: 13, color: subTextColor),                               // نص ثانوي
        labelSmall: GoogleFonts.tajawal(fontSize: 11, color: subTextColor),                               // نص صغير
      ),
      // نمط شريط التطبيق العلوي (AppBar)
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,                         // بدون ظل
        scrolledUnderElevation: 0.5,          // ظل خفيف عند التمرير
        shadowColor: Colors.black12,
        iconTheme: const IconThemeData(color: textColor),
        titleTextStyle: GoogleFonts.tajawal(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
        centerTitle: true,                    // توسيط العنوان
      ),
      // نمط البطاقات (Cards)
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade100)),
        margin: EdgeInsets.zero,
      ),
      // نمط حقول الإدخال (TextFields)
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF1F5F9),   // خلفية رمادية فاتحة
        hintStyle: GoogleFonts.tajawal(color: subTextColor, fontSize: 14),
        labelStyle: GoogleFonts.tajawal(color: subTextColor, fontSize: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: primaryColor, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: dangerColor)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      // نمط الأزرار المرفوعة (ElevatedButtons)
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,       // لون الخلفية
          foregroundColor: Colors.white,       // لون النص
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 24),
          textStyle: GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 15),
        ),
      ),
      // نمط الأزرار المحيطة (OutlinedButtons)
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          side: const BorderSide(color: primaryColor),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
        ),
      ),
      // نمط شريط التنقل السفلي
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        elevation: 20,                         // ظل قوي للتمييز
        selectedItemColor: primaryColor,       // لون العنصر المحدد
        unselectedItemColor: subTextColor,     // لون العناصر غير المحددة
        selectedLabelStyle: GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 11),
        unselectedLabelStyle: GoogleFonts.tajawal(fontSize: 11),
        type: BottomNavigationBarType.fixed,   // عرض ثابت لجميع العناصر
        showUnselectedLabels: true,            // إظهار تسميات العناصر غير المحددة
      ),
      // نمط خط الفاصل
      dividerTheme: const DividerThemeData(color: Color(0xFFEEF0F4), thickness: 1, space: 1),
      // نمط شريط الإشعار السفلي (SnackBar)
      snackBarTheme: SnackBarThemeData(
        backgroundColor: textColor,
        behavior: SnackBarBehavior.floating,   // يطفو فوق المحتوى
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentTextStyle: GoogleFonts.tajawal(color: Colors.white, fontSize: 14),
      ),
      // نمط مفتاح التبديل (Switch)
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? primaryColor : Colors.white),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? primaryColor.withValues(alpha: 0.4) : Colors.grey.shade300),
      ),
      // نمط مؤشر التحميل الدائري
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: primaryColor),
      splashFactory: InkRipple.splashFactory,  // تأثير موجة اللمس
    );
  }

  // ── الثيم الداكن (Dark Theme) ──────────────────────────────────────
  static ThemeData get darkTheme {
    // ألوان خاصة بالوضع الداكن
    const darkBg      = Color(0xFF0F0F1A); // خلفية داكنة جداً (تقريباً أسود)
    const darkCard    = Color(0xFF1C1C2E); // خلفية البطاقات
    const darkSurface = Color(0xFF252540); // سطح الحاويات
    final base = ThemeData(
      brightness: Brightness.dark,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: darkBg,
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        secondary: secondaryColor,
        surface: darkCard,
        error: dangerColor,
      ),
    );
    return base.copyWith(
      // نمط الخطوط للوضع الداكن - نصوص بيضاء
      textTheme: GoogleFonts.tajawalTextTheme(base.textTheme).copyWith(
        displayLarge: GoogleFonts.tajawal(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white),
        headlineMedium: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
        titleLarge: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
        bodyLarge: GoogleFonts.tajawal(fontSize: 15, color: const Color(0xDEFFFFFF)),  // أبيض 87%
        bodyMedium: GoogleFonts.tajawal(fontSize: 13, color: const Color(0x99FFFFFF)), // أبيض 60%
        labelSmall: GoogleFonts.tajawal(fontSize: 11, color: const Color(0x8AFFFFFF)), // أبيض 54%
      ),
      // نمط AppBar للوضع الداكن
      appBarTheme: AppBarTheme(
        backgroundColor: darkCard,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: GoogleFonts.tajawal(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        centerTitle: true,
      ),
      // نمط البطاقات للوضع الداكن
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.white.withValues(alpha: 0.06))),
        margin: EdgeInsets.zero,
      ),
      // نمط حقول الإدخال للوضع الداكن
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurface,                // خلفية داكنة للحقول
        hintStyle: GoogleFonts.tajawal(color: Colors.white38, fontSize: 14),
        labelStyle: GoogleFonts.tajawal(color: Colors.white54, fontSize: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: primaryColor, width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      // نمط الأزرار المرفوعة للوضع الداكن
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 24),
          textStyle: GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 15),
        ),
      ),
      // نمط شريط التنقل السفلي للوضع الداكن
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: darkCard,
        elevation: 20,
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.white38,    // أبيض شفاف للعناصر غير المحددة
        selectedLabelStyle: GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 11),
        unselectedLabelStyle: GoogleFonts.tajawal(fontSize: 11),
        type: BottomNavigationBarType.fixed,
      ),
      // نمط خط الفاصل للوضع الداكن
      dividerTheme: DividerThemeData(color: Colors.white.withValues(alpha: 0.07), thickness: 1, space: 1),
      // نمط SnackBar للوضع الداكن
      snackBarTheme: SnackBarThemeData(
        backgroundColor: darkSurface,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentTextStyle: GoogleFonts.tajawal(color: Colors.white, fontSize: 14),
      ),
      // نمط مفتاح التبديل للوضع الداكن
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? primaryColor : Colors.white38),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? primaryColor.withValues(alpha: 0.4) : Colors.white12),
      ),
      // نمط مؤشر التحميل للوضع الداكن
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: primaryColor),
    );
  }
}
