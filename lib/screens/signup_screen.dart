import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/screens/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _securityQuestionController = TextEditingController();
  final _securityAnswerController = TextEditingController();
  final _dbHelper = DatabaseHelper();
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _securityQuestionController.dispose();
    _securityAnswerController.dispose();
    super.dispose();
  }

  Future<void> _handleSignUp() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirm = _confirmPasswordController.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty || confirm.isEmpty) {
      _showError('يرجى تعبئة الاسم والبريد وكلمة المرور');
      return;
    }
    if (!email.contains('@')) {
      _showError('يرجى إدخال بريد إلكتروني صحيح');
      return;
    }
    if (password.length < 6) {
      _showError('كلمة المرور يجب أن تكون 6 أحرف على الأقل');
      return;
    }
    if (password != confirm) {
      _showError('كلمة المرور وتأكيدها غير متطابقتين');
      return;
    }

    setState(() => _isLoading = true);
    try {
      // 1. سجّل في SQLite (يعمل دائماً)
      final user = await _dbHelper.registerUser(
        name, email, password,
        securityQuestion: _securityQuestionController.text.trim().isNotEmpty
            ? _securityQuestionController.text.trim()
            : null,
        securityAnswer: _securityAnswerController.text.trim().isNotEmpty
            ? _securityAnswerController.text.trim()
            : null,
      );

      // 2. حاول في Firebase (اختياري)
      try {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email, password: password,
        );
        await cred.user?.updateDisplayName(name);
      } on FirebaseAuthException catch (e) {
        if (e.code != 'email-already-in-use') {
          // تجاهل - SQLite كافٍ
        }
      } catch (_) {}

      setState(() => _isLoading = false);

      if (user != null) {
        await _dbHelper.saveUserProfile({
          'uid': user.id, 'name': name, 'email': email, 'phone': '',
        });
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('last_logged_in_email', email);
        if (mounted) {
          Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const HomeScreen()),
          );
        }
      } else {
        _showError('البريد الإلكتروني مستخدم بالفعل');
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showError(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _handleGoogleSignUp() async {
    setState(() => _isGoogleLoading = true);
    try {
      final account = await GoogleSignIn().signIn();
      if (account == null) {
        setState(() => _isGoogleLoading = false);
        return;
      }
      final auth = await account.authentication;
      final cred = GoogleAuthProvider.credential(
        accessToken: auth.accessToken, idToken: auth.idToken,
      );
      final userCred = await FirebaseAuth.instance.signInWithCredential(cred);
      final fbUser = userCred.user!;

      // تسجيل أو تسجيل دخول في SQLite
      var localUser = await _dbHelper.login(fbUser.email ?? '', '');
      localUser ??= await _dbHelper.registerUser(
        fbUser.displayName ?? 'مستخدم Google',
        fbUser.email ?? '',
        fbUser.uid,
      );

      await _dbHelper.saveUserProfile({
        'uid': fbUser.uid, 'name': fbUser.displayName ?? '',
        'email': fbUser.email ?? '', 'phone': '',
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_logged_in_email', fbUser.email ?? '');

      setState(() => _isGoogleLoading = false);
      if (mounted) {
        Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } catch (e) {
      setState(() => _isGoogleLoading = false);
      _showError('فشل التسجيل بـ Google');
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: AppTheme.dangerColor,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: isDark
                ? [const Color(0xFF1A1A2E), const Color(0xFF16213E)]
                : [const Color(0xFFF8F9FF), const Color(0xFFEEF2FF)],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── رأس الصفحة ──
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios_new),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('إنشاء حساب جديد 🎉',
                      style: theme.textTheme.displayLarge?.copyWith(fontSize: 26),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 6),
                  const Text('انضم إلى محمود لتوصيل الطلبات',
                      style: TextStyle(color: AppTheme.subTextColor, fontSize: 14),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 28),

                  // ── Google Sign Up ──
                  OutlinedButton.icon(
                    onPressed: _isGoogleLoading ? null : _handleGoogleSignUp,
                    icon: _isGoogleLoading
                        ? const SizedBox(width: 18, height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Image.network(
                            'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/768px-Google_%22G%22_logo.svg.png',
                            width: 22, height: 22,
                            errorBuilder: (_, __, ___) => const Icon(Icons.g_mobiledata)),
                    label: const Text('التسجيل بحساب Google',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      side: BorderSide(color: Colors.grey.withValues(alpha: 0.4)),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── فاصل ──
                  Row(children: [
                    Expanded(child: Divider(color: Colors.grey.withValues(alpha: 0.3))),
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Text('أو بالبريد الإلكتروني',
                            style: TextStyle(color: Colors.grey, fontSize: 12))),
                    Expanded(child: Divider(color: Colors.grey.withValues(alpha: 0.3))),
                  ]),
                  const SizedBox(height: 20),

                  // ── حقل الاسم ──
                  _buildField(_nameController, 'الاسم الكامل', Icons.person_outline),
                  const SizedBox(height: 14),

                  // ── حقل البريد ──
                  _buildField(_emailController, 'البريد الإلكتروني', Icons.email_outlined,
                      keyboard: TextInputType.emailAddress),
                  const SizedBox(height: 14),

                  // ── كلمة المرور ──
                  _buildField(_passwordController, 'كلمة المرور', Icons.lock_outline,
                      obscure: _obscurePassword,
                      suffix: IconButton(
                        icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                            color: Colors.grey, size: 20),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      )),
                  const SizedBox(height: 14),

                  // ── تأكيد كلمة المرور ──
                  _buildField(_confirmPasswordController, 'تأكيد كلمة المرور', Icons.lock_outline,
                      obscure: _obscureConfirm,
                      suffix: IconButton(
                        icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                            color: Colors.grey, size: 20),
                        onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                      )),
                  const SizedBox(height: 14),

                  // ── سؤال الأمان (اختياري) ──
                  ExpansionTile(
                    title: const Text('سؤال الأمان (اختياري)',
                        style: TextStyle(fontSize: 14, color: AppTheme.subTextColor)),
                    leading: const Icon(Icons.security_outlined, color: AppTheme.primaryColor),
                    children: [
                      const SizedBox(height: 8),
                      _buildField(_securityQuestionController,
                          'السؤال (مثال: ما اسم مدرستك؟)', Icons.help_outline),
                      const SizedBox(height: 10),
                      _buildField(_securityAnswerController, 'الإجابة', Icons.question_answer_outlined),
                      const SizedBox(height: 8),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── زر التسجيل ──
                  Container(
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                          colors: [AppTheme.primaryColor, Color(0xFFE84040)]),
                      boxShadow: [BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.35),
                        blurRadius: 12, offset: const Offset(0, 4),
                      )],
                    ),
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleSignUp,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _isLoading
                          ? const SizedBox(width: 22, height: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                          : const Text('إنشاء الحساب',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ),
                  const SizedBox(height: 20),

                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('لديك حساب؟', style: TextStyle(color: AppTheme.subTextColor)),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('تسجيل دخول',
                          style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
                    ),
                  ]),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon,
      {TextInputType? keyboard, bool obscure = false, Widget? suffix}) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboard,
      obscureText: obscure,
      style: const TextStyle(fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 22),
        suffixIcon: suffix,
        filled: true,
        fillColor: Theme.of(context).cardColor,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}
