// ============================================================
// شاشة استعادة كلمة المرور (Forgot Password Screen)
// تعتمد على نظام سؤال الأمان المخزن في SQLite
// تسير في 3 خطوات: البريد الإلكتروني ← سؤال الأمان ← كلمة مرور جديدة
// ============================================================

import 'package:flutter/material.dart';                         // مكتبة Flutter الأساسية
import 'package:mahmoud_delivery/theme/app_theme.dart';         // ألوان وثيم التطبيق
import 'package:mahmoud_delivery/models/database_helper.dart';  // قاعدة البيانات المحلية للتحقق من المستخدم
import 'package:mahmoud_delivery/models/app_models.dart';       // نموذج AppUser لتخزين بيانات المستخدم

/// شاشة استعادة كلمة المرور عبر سؤال الأمان
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();       // حقل إدخال البريد الإلكتروني
  final _answerController = TextEditingController();      // حقل إدخال إجابة سؤال الأمان
  final _newPasswordController = TextEditingController(); // حقل إدخال كلمة المرور الجديدة
  final _dbHelper = DatabaseHelper();                     // مساعد قاعدة البيانات

  bool _isLoading = false;     // حالة التحميل
  int _step = 1;               // الخطوة الحالية: 1=بريد، 2=سؤال أمان، 3=كلمة مرور جديدة
  AppUser? _user;              // بيانات المستخدم المُسترَد
  String? _errorMessage;       // رسالة الخطأ (إن وجدت)

  /// الخطوة 1: التحقق من وجود البريد الإلكتروني في قاعدة البيانات
  Future<void> _checkEmail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final db = await _dbHelper.database;
      // البحث عن المستخدم بالبريد الإلكتروني في جدول users
      final results = await db.query(
        'users',
        where: 'email = ?',
        whereArgs: [_emailController.text.trim()],
      );

      if (results.isNotEmpty) {
        final user = AppUser.fromMap(results.first);
        // التحقق من وجود سؤال أمان للحساب
        if (user.securityQuestion != null && user.securityQuestion!.isNotEmpty) {
          setState(() {
            _user = user;
            _step = 2; // الانتقال لخطوة سؤال الأمان
          });
        } else {
          setState(() {
            _errorMessage = 'هذا الحساب لم يقم بإعداد سؤال أمان. لا يمكن استعادة كلمة المرور.';
          });
        }
      } else {
        setState(() {
          _errorMessage = 'البريد الإلكتروني غير موجود.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'حدث خطأ. حاول مرة أخرى.';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// الخطوة 2: التحقق من صحة إجابة سؤال الأمان
  /// المقارنة غير حساسة لحالة الأحرف ومحررة من المسافات
  void _verifyAnswer() {
    if (_user?.securityAnswer?.toLowerCase().trim() == _answerController.text.toLowerCase().trim()) {
      setState(() {
        _step = 3; // الإجابة صحيحة - الانتقال لخطوة كلمة المرور
        _errorMessage = null;
      });
    } else {
      setState(() {
        _errorMessage = 'الإجابة غير صحيحة.';
      });
    }
  }

  /// الخطوة 3: تحديث كلمة المرور في قاعدة البيانات
  Future<void> _resetPassword() async {
    if (_newPasswordController.text.length < 6) {
      setState(() {
        _errorMessage = 'كلمة المرور يجب أن تكون 6 أحرف على الأقل.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // تحديث كلمة المرور في قاعدة البيانات
      await _dbHelper.updateUserPassword(_user!.id, _newPasswordController.text);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تغيير كلمة المرور بنجاح. يمكنك الآن تسجيل الدخول.')),
        );
        Navigator.pop(context); // العودة لشاشة تسجيل الدخول
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'حدث خطأ أثناء تغيير كلمة المرور.';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('استعادة كلمة المرور'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // أيقونة قفل الاستعادة
            const Icon(Icons.lock_reset, size: 80, color: AppTheme.primaryColor),
            const SizedBox(height: 24),

            // عرض رسالة الخطأ عند وجودها
            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Colors.red.shade700),
                  textAlign: TextAlign.center,
                ),
              ),

            // ── الخطوة 1: إدخال البريد الإلكتروني ──
            if (_step == 1) ...[
              const Text('أدخل البريد الإلكتروني المرتبط بحسابك:', style: TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              TextField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: 'البريد الإلكتروني',
                  prefixIcon: const Icon(Icons.email),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 24),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(onPressed: _checkEmail, child: const Text('متابعة')),

            // ── الخطوة 2: سؤال الأمان ──
            ] else if (_step == 2) ...[
              const Text('أجب على سؤال الأمان الخاص بك:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              // عرض سؤال الأمان في حاوية ملونة
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _user!.securityQuestion!,
                  style: const TextStyle(fontSize: 18, color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _answerController,
                decoration: InputDecoration(
                  labelText: 'الإجابة',
                  prefixIcon: const Icon(Icons.question_answer),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(onPressed: _verifyAnswer, child: const Text('تحقق')),

            // ── الخطوة 3: كلمة المرور الجديدة ──
            ] else if (_step == 3) ...[
              const Text('أدخل كلمة المرور الجديدة:', style: TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              TextField(
                controller: _newPasswordController,
                decoration: InputDecoration(
                  labelText: 'كلمة المرور الجديدة',
                  prefixIcon: const Icon(Icons.lock),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                obscureText: true, // إخفاء النص للأمان
              ),
              const SizedBox(height: 24),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(onPressed: _resetPassword, child: const Text('تغيير كلمة المرور')),
            ],
          ],
        ),
      ),
    );
  }
}
