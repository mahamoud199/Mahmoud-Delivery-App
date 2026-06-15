// ============================================================
// الملف الرئيسي للتطبيق - نقطة بداية تشغيل تطبيق وصّل
// يقوم بتهيئة Firebase والـ Providers ويعرض شاشة السبلاش
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:mahmoud_delivery/firebase_options.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/screens/splash_screen.dart';
import 'package:mahmoud_delivery/l10n/app_localizations.dart';
import 'package:mahmoud_delivery/services/language_provider.dart';
import 'package:mahmoud_delivery/services/theme_provider.dart';
import 'package:mahmoud_delivery/services/favorites_provider.dart';
import 'package:mahmoud_delivery/services/cart_provider.dart';
import 'package:mahmoud_delivery/services/notification_service.dart';

/// نقطة الدخول الرئيسية للتطبيق
void main() async {
  // ضمان تهيئة ربط Flutter قبل تشغيل أي كود غير متزامن
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة Firebase - يعمل مع أو بدون اتصال انترنت
  // في حال الفشل، يتحول التطبيق تلقائياً إلى قاعدة البيانات المحلية SQLite
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    
    // تهيئة الإشعارات وطلب الصلاحيات (كاميرا، إشعارات، موقع)
    await NotificationService().init();
  } catch (e) {
    // فشل تهيئة Firebase - سيعمل التطبيق بالوضع المحلي (SQLite)
    debugPrint('Firebase init error: $e');
  }

  // تشغيل التطبيق
  runApp(const MahmoudDeliveryApp());
}

/// الـ Widget الجذري للتطبيق
/// يحتوي على جميع الـ Providers اللازمة للحالة العامة
class MahmoudDeliveryApp extends StatelessWidget {
  const MahmoudDeliveryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      // تسجيل جميع مزودي الحالة (State Providers) للتطبيق
      providers: [
        ChangeNotifierProvider(create: (_) => LanguageProvider()),  // مزود اللغة (عربي/إنجليزي)
        ChangeNotifierProvider(create: (_) => ThemeProvider()),     // مزود الثيم (فاتح/داكن)
        ChangeNotifierProvider(create: (_) => FavoritesProvider()), // مزود المفضلة
        ChangeNotifierProvider(create: (_) => CartProvider()),      // مزود سلة التسوق
      ],
      child: Consumer2<LanguageProvider, ThemeProvider>(
        // نستمع لتغييرات اللغة والثيم لإعادة بناء التطبيق
        builder: (context, languageProvider, themeProvider, _) {
          return MaterialApp(
            title: 'وصّل',                              // عنوان التطبيق
            debugShowCheckedModeBanner: false,          // إخفاء شريط Debug
            theme: AppTheme.lightTheme,                 // الثيم الفاتح
            darkTheme: AppTheme.darkTheme,              // الثيم الداكن
            themeMode: themeProvider.themeMode,         // وضع الثيم الحالي
            locale: languageProvider.locale,            // اللغة الحالية
            localizationsDelegates: const [
              AppLocalizationsDelegate(),                       // مفوّض الترجمة الخاص بالتطبيق
              GlobalMaterialLocalizations.delegate,             // ترجمة مكونات Material
              GlobalWidgetsLocalizations.delegate,              // ترجمة مكونات Widgets
              GlobalCupertinoLocalizations.delegate,            // ترجمة مكونات Cupertino (iOS)
            ],
            supportedLocales: const [
              Locale('ar'), // العربية
              Locale('en'), // الإنجليزية
            ],
            builder: (context, child) {
              // تحديد اتجاه النص بناءً على اللغة الحالية
              return Directionality(
                textDirection: Localizations.localeOf(context).languageCode == 'ar'
                    ? TextDirection.rtl  // اليمين لليسار للعربية
                    : TextDirection.ltr, // اليسار لليمين للإنجليزية
                child: child!,
              );
            },
            home: const SplashScreen(), // الشاشة الأولى عند تشغيل التطبيق
          );
        },
      ),
    );
  }
}
