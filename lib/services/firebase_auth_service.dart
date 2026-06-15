import 'package:firebase_auth/firebase_auth.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/models/app_models.dart';

/// خدمة المصادقة - تدمج Firebase Auth مع قاعدة بيانات SQLite المحلية
// REVIEW: Intentionally bypassed. login_screen implements Firebase auth directly. Left here for reference or future-use.
class FirebaseAuthService {
  static final FirebaseAuthService _instance = FirebaseAuthService._internal();
  factory FirebaseAuthService() => _instance;
  FirebaseAuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseHelper _dbHelper = DatabaseHelper();

  // الحصول على المستخدم الحالي من Firebase
  User? get currentFirebaseUser => _auth.currentUser;

  // Stream لمراقبة حالة تسجيل الدخول
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// تسجيل الدخول بالبريد وكلمة المرور
  /// يجرب Firebase أولاً، ثم SQLite كاحتياط
  Future<AppUser?> signIn(String email, String password) async {
    // 1. محاولة Firebase
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      if (credential.user != null) {
        // Firebase نجح - احفظ البروفايل محلياً
        await _dbHelper.saveUserProfile({
          'uid': credential.user!.uid,
          'name': credential.user!.displayName ?? email.split('@')[0],
          'email': credential.user!.email ?? email,
          'phone': credential.user!.phoneNumber ?? '',
        });
        return AppUser(
          id: credential.user!.uid,
          fullName: credential.user!.displayName ?? email.split('@')[0],
          email: credential.user!.email ?? email,
          phone: credential.user!.phoneNumber ?? '',
        );
      }
    } on FirebaseAuthException catch (e) {
      // إذا Firebase فشل لأسباب شبكة أو المستخدم غير موجود في Firebase
      // نُجرّب SQLite المحلي
      if (e.code == 'network-request-failed' ||
          e.code == 'user-not-found' ||
          e.code == 'invalid-credential') {
        return await _dbHelper.login(email.trim(), password.trim());
      }
      // خطأ حقيقي من Firebase (كلمة مرور خاطئة)
      throw _translateFirebaseError(e);
    } catch (_) {
      // أي خطأ آخر - نُجرّب SQLite
      return await _dbHelper.login(email.trim(), password.trim());
    }
    return null;
  }

  /// إنشاء حساب جديد
  Future<AppUser?> createAccount({
    required String fullName,
    required String email,
    required String password,
    String? securityQuestion,
    String? securityAnswer,
  }) async {
    // 1. أنشئ في SQLite أولاً (يضمن العمل دون انترنت)
    final localUser = await _dbHelper.registerUser(
      fullName,
      email.trim(),
      password.trim(),
      securityQuestion: securityQuestion,
      securityAnswer: securityAnswer,
    );

    // 2. حاول الإنشاء في Firebase أيضاً (للـ sync)
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      await credential.user?.updateDisplayName(fullName);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        // موجود في Firebase - حسناً
      }
      // تجاهل باقي أخطاء Firebase - السجل المحلي كافٍ
    } catch (_) {
      // تجاهل - SQLite هو المصدر الأساسي
    }

    if (localUser != null) {
      await _dbHelper.saveUserProfile({
        'uid': localUser.id,
        'name': fullName,
        'email': email.trim(),
        'phone': '',
      });
    }
    return localUser;
  }

  /// تسجيل الخروج
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {}
    // مسح البروفايل المحلي
    await _dbHelper.saveUserProfile({
      'uid': '', 'name': '', 'email': '', 'phone': ''
    });
  }

  /// إعادة تعيين كلمة المرور عبر Firebase
  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  String _translateFirebaseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'wrong-password':
      case 'invalid-credential':
        return 'كلمة المرور غير صحيحة.';
      case 'user-not-found':
        return 'البريد الإلكتروني غير مسجل.';
      case 'email-already-in-use':
        return 'البريد الإلكتروني مستخدم بالفعل.';
      case 'weak-password':
        return 'كلمة المرور ضعيفة جداً (6 أحرف على الأقل).';
      case 'invalid-email':
        return 'صيغة البريد الإلكتروني غير صحيحة.';
      case 'too-many-requests':
        return 'محاولات كثيرة. انتظر قليلاً وحاول مجدداً.';
      case 'network-request-failed':
        return 'لا يوجد اتصال بالإنترنت.';
      default:
        return 'خطأ في تسجيل الدخول: ${e.message}';
    }
  }
}
