// ============================================================
// إعدادات Firebase - تم توليد هذا الملف بناءً على google-services.json
// المشروع: seerha-830fa
// يحتوي على بيانات الاتصال بمشروع Firebase الخاص بالتطبيق
// ============================================================

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// كلاس إعدادات Firebase الافتراضية
/// يُحدد إعدادات الاتصال بناءً على المنصة الحالية (Android/iOS/Web)
class DefaultFirebaseOptions {
  /// الحصول على إعدادات Firebase المناسبة للمنصة الحالية
  static FirebaseOptions get currentPlatform {
    // التحقق من أنه ليس تطبيق ويب (غير مدعوم حالياً)
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web.',
      );
    }
    // تحديد الإعدادات بناءً على نظام التشغيل
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android; // إعدادات Android
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for ios.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  /// إعدادات Firebase الخاصة بمنصة Android
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAmKlWrAEFDcZkaZ7XxQhaeqEFvDn1i0LY',           // مفتاح API
    appId: '1:421588856894:android:8cf20783d0bde64d4ca16f',      // معرف التطبيق
    messagingSenderId: '421588856894',                             // معرف إرسال الرسائل
    projectId: 'seerha-830fa',                                    // معرف المشروع
    storageBucket: 'seerha-830fa.firebasestorage.app',           // رابط التخزين
  );
}
