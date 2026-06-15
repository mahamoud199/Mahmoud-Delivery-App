// ============================================================
// خدمة المصادقة البيومترية (BiometricsService)
// تدعم تسجيل الدخول ببصمة الإصبع والتعرف على الوجه
// تعمل على Android وiOS مع معالجة شاملة للأخطاء
// ============================================================

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// خدمة المصادقة البيومترية
/// توفر واجهة موحدة للمصادقة بالبصمة والوجه على جميع الأجهزة
class BiometricsService {
  final LocalAuthentication _auth = LocalAuthentication(); // مكتبة المصادقة المحلية

  /// التحقق مما إذا كانت المصادقة البيومترية متاحة على هذا الجهاز
  /// يتحقق من وجود أجهزة استشعار بيومترية أو قفل شاشة مُفعَّل
  Future<bool> isBiometricsAvailable() async {
    try {
      final bool canCheck = await _auth.canCheckBiometrics; // هل يوجد جهاز استشعار؟
      final bool isSupported = await _auth.isDeviceSupported(); // هل الجهاز مدعوم؟
      return canCheck || isSupported;
    } on PlatformException catch (e) {
      debugPrint('[BiometricsService] isBiometricsAvailable error: ${e.code}');
      return false;
    }
  }

  /// إرجاع قائمة أنواع البيومترية المسجلة والمتاحة على الجهاز
  /// (بصمة إصبع، تعرف على وجه، إلخ)
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } on PlatformException catch (e) {
      debugPrint('[BiometricsService] getAvailableBiometrics error: ${e.code}');
      return [];
    }
  }

  /// التحقق مما إذا كان التعرف على الوجه متاحاً ومُسجَّلاً
  /// على iOS: Face ID - على Android: face unlock للأجهزة الداعمة له
  /// بعض أجهزة Android تُصنّف التعرف على الوجه ضمن strong/weak
  Future<bool> isFaceRecognitionAvailable() async {
    try {
      final biometrics = await getAvailableBiometrics();
      debugPrint('[BiometricsService] Available biometrics: $biometrics');

      if (Platform.isIOS) {
        // iOS يستخدم Face ID صراحةً
        return biometrics.contains(BiometricType.face);
      }

      // Android: BiometricType.face للأجهزة التي تدعم face unlock
      // بعض الشركات المصنعة تُصنّفه كـ strong أو weak
      return biometrics.contains(BiometricType.face) ||
          biometrics.contains(BiometricType.strong) ||
          biometrics.contains(BiometricType.weak);
    } on PlatformException catch (e) {
      debugPrint('[BiometricsService] isFaceRecognitionAvailable error: ${e.code}');
      return false;
    }
  }

  /// التحقق مما إذا كانت بصمة الإصبع متاحة ومُسجَّلة
  Future<bool> isFingerprintAvailable() async {
    try {
      final biometrics = await getAvailableBiometrics();
      // BiometricType.strong يشمل بصمة الإصبع على بعض أجهزة Android
      return biometrics.contains(BiometricType.fingerprint) ||
          biometrics.contains(BiometricType.strong);
    } on PlatformException catch (e) {
      debugPrint('[BiometricsService] isFingerprintAvailable error: ${e.code}');
      return false;
    }
  }

  /// المصادقة البيومترية العامة - تستخدم أي بيومتري مُسجَّل على الجهاز
  /// [reason] - الرسالة التي تظهر للمستخدم شارحةً سبب طلب المصادقة
  Future<bool> authenticate({String? reason}) async {
    try {
      final bool available = await isBiometricsAvailable();
      if (!available) return false; // لا توجد بيومترية متاحة

      return await _auth.authenticate(
        localizedReason: reason ?? 'يرجى المصادقة للدخول إلى التطبيق',
      );
    } on PlatformException catch (e) {
      debugPrint('[BiometricsService] authenticate error: ${e.code}');
      return false;
    }
  }

  /// المصادقة بالتعرف على الوجه
  /// على Android: BiometricPrompt يختار الوجه تلقائياً إذا كان مُسجَّلاً
  /// عند فشل التعرف على الوجه، يتراجع إلى المصادقة العامة
  Future<bool> authenticateWithFace() async {
    try {
      final available = await isBiometricsAvailable();
      if (!available) return false;

      return await _auth.authenticate(
        localizedReason: 'يرجى النظر إلى الكاميرا للتحقق من هويتك',
      );
    } on PlatformException catch (e) {
      debugPrint('[BiometricsService] authenticateWithFace error: ${e.code}');
      // إذا كان الجهاز مقفلاً مؤقتاً أو دائماً، لا نُكرر المحاولة
      if (e.code == 'LockedOut' || e.code == 'PermanentlyLockedOut') return false;
      // محاولة المصادقة العامة كبديل
      return authenticate(reason: 'يرجى التحقق من هويتك للدخول');
    }
  }

  /// المصادقة ببصمة الإصبع تحديداً
  Future<bool> authenticateWithFingerprint() async {
    try {
      final available = await isBiometricsAvailable();
      if (!available) return false;

      return await _auth.authenticate(
        localizedReason: 'يرجى وضع إصبعك على مستشعر البصمة',
      );
    } on PlatformException catch (e) {
      debugPrint('[BiometricsService] authenticateWithFingerprint error: ${e.code}');
      return false;
    }
  }
}
