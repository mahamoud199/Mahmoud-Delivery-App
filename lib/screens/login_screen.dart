import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/screens/home_screen.dart';
import 'package:mahmoud_delivery/screens/signup_screen.dart';
import 'package:mahmoud_delivery/screens/admin_dashboard.dart';
import 'package:mahmoud_delivery/screens/forgot_password_screen.dart';
import 'package:mahmoud_delivery/screens/driver_dashboard_screen.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/services/biometrics_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _obscurePassword = true;
  bool _isBiometricsAvailable = false;
  bool _isFaceAvailable = false;
  bool _isFingerprintAvailable = false;
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  final BiometricsService _biometricsService = BiometricsService();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final _secureStorage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
    _checkBiometrics();
    _loadLastEmail();
  }

  @override
  void dispose() {
    _animController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _checkBiometrics() async {
    final prefs = await SharedPreferences.getInstance();
    final isEnabledInSettings = prefs.getBool('biometric_enabled') ?? false;
    
    if (!isEnabledInSettings) {
      if (mounted) setState(() { _isBiometricsAvailable = false; _isFaceAvailable = false; _isFingerprintAvailable = false; });
      return;
    }

    final available = await _biometricsService.isBiometricsAvailable();
    if (!available || !mounted) return;
    final face = await _biometricsService.isFaceRecognitionAvailable();
    final finger = await _biometricsService.isFingerprintAvailable();
    if (mounted) {
      setState(() {
        _isBiometricsAvailable = face || finger;
        _isFaceAvailable = face;
        _isFingerprintAvailable = finger;
      });
    }
  }

  Future<void> _loadLastEmail() async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getString('last_logged_in_email');
    if (last != null && last.isNotEmpty && mounted) {
      setState(() => _emailController.text = last);
    }
  }

  // ── تسجيل الدخول بالبريد وكلمة المرور ──
  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showError('يرجى إدخال البريد الإلكتروني وكلمة المرور');
      return;
    }
    if (!email.contains('@')) {
      _showError('يرجى إدخال بريد إلكتروني صحيح');
      return;
    }

    setState(() => _isLoading = true);

    try {
      AppUser? user;

      // جرّب Firebase أولاً
      try {
        final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email, password: password,
        );
        if (cred.user != null) {
          // تحقق هل هو أدمن في SQLite
          final localUser = await _dbHelper.login(email, password);
          user = localUser ?? AppUser(
            id: cred.user!.uid,
            fullName: cred.user!.displayName ?? email.split('@')[0],
            email: email,
            phone: '',
          );
        }
      } on FirebaseAuthException catch (e) {
        if (e.code == 'network-request-failed' ||
            e.code == 'user-not-found' ||
            e.code == 'invalid-credential' ||
            e.code == 'CONFIGURATION_NOT_FOUND') {
          // تراجع إلى SQLite
          user = await _dbHelper.login(email, password);
        } else {
          throw Exception(_translateFirebaseError(e));
        }
      }

      setState(() => _isLoading = false);

      if (user != null) {
        // حفظ بيانات الدخول للبصمة
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('last_logged_in_email', email);
        await _secureStorage.write(key: 'last_logged_in_password', value: password);
        await _dbHelper.saveUserProfile({
          'uid': user.id, 'name': user.fullName,
          'email': user.email, 'phone': user.phone,
        });

        if (mounted) _navigateByRole(user);
      } else {
        _showError('البريد الإلكتروني أو كلمة المرور غير صحيحة');
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showError(e.toString().replaceAll('Exception: ', ''));
    }
  }

  // ── تسجيل الدخول بـ Google ──
  Future<void> _handleGoogleSignIn() async {
    setState(() => _isGoogleLoading = true);
    try {
      // تهيئة GoogleSignIn
      final GoogleSignIn googleSignIn = GoogleSignIn(
        scopes: ['email', 'profile'],
      );

      // تسجيل الخروج من أي جلسة سابقة لضمان ظهور شاشة اختيار الحساب
      await googleSignIn.signOut();

      final GoogleSignInAccount? account = await googleSignIn.signIn();
      if (account == null) {
        // المستخدم ألغى تسجيل الدخول
        setState(() => _isGoogleLoading = false);
        return;
      }

      final auth = await account.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: auth.accessToken,
        idToken: auth.idToken,
      );

      final userCred = await FirebaseAuth.instance.signInWithCredential(credential);
      final fbUser = userCred.user!;

      // ── مزامنة SQLite (لا تُوقف التطبيق عند الفشل) ──
      AppUser? localUser;
      try {
        localUser = await _dbHelper.getUserByEmail(fbUser.email ?? '');
        localUser ??= await _dbHelper.registerUser(
          fbUser.displayName ?? 'مستخدم Google',
          fbUser.email ?? '',
          fbUser.uid,
        );
        if (localUser != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('last_logged_in_email', fbUser.email ?? '');
          await _dbHelper.saveUserProfile({
            'uid': fbUser.uid, 'name': fbUser.displayName ?? localUser.fullName,
            'email': fbUser.email ?? '', 'phone': fbUser.phoneNumber ?? '',
          });
        }
      } catch (sqliteErr) {
        debugPrint('SQLite sync skipped: $sqliteErr');
      }

      setState(() => _isGoogleLoading = false);

      // ✅ الانتقال (يعمل حتى لو SQLite فشلت)
      if (!mounted) return;
      _navigateByRole(localUser ?? AppUser(
        id: fbUser.uid,
        fullName: fbUser.displayName ?? fbUser.email?.split('@')[0] ?? 'مستخدم',
        email: fbUser.email ?? '',
        phone: fbUser.phoneNumber ?? '',
      ));

    } catch (e) {
      setState(() => _isGoogleLoading = false);
      final msg = e.toString();
      if (msg.contains('sign_in_cancelled') || msg.contains('canceled') || msg.contains('sign_in_canceled')) {
        return;
      } else if (msg.contains('ApiException: 10') || msg.contains('DEVELOPER_ERROR') || msg.contains('developer_error')) {
        _showError('⚠️ SHA-1 مفقودة في Firebase Console\nProject Settings → Your App → Add Fingerprint');
      } else if (msg.contains('network') || msg.contains('NETWORK') || msg.contains('ApiException: 7')) {
        _showError('لا يوجد اتصال بالإنترنت');
      } else if (msg.contains('FirebaseAuthException') || msg.contains('firebase')) {
        _showError('خطأ Firebase: تأكد من تفعيل Google Sign-In في Authentication');
      } else {
        _showError('خطأ: ${msg.length > 100 ? msg.substring(0, 100) : msg}');
      }
    }
  }

  // ── تسجيل الدخول بالبصمة/الوجه ──
  Future<void> _handleBiometricAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final lastEmail = prefs.getString('last_logged_in_email');
    final lastPassword = await _secureStorage.read(key: 'last_logged_in_password');

    if (lastEmail == null || lastEmail.isEmpty || lastPassword == null) {
      _showError('يجب تسجيل الدخول بكلمة المرور أولاً لتفعيل البصمة');
      return;
    }

    final authenticated = await _biometricsService.authenticate();
    if (authenticated) {
      _emailController.text = lastEmail;
      _passwordController.text = lastPassword;
      _handleLogin();
    }
  }

  void _navigateByRole(AppUser user) {
    Widget destination;
    if (user.role == UserRole.admin) {
      destination = const AdminDashboard();
    } else if (user.role == UserRole.driver) {
      destination = const DriverDashboardScreen();
    } else {
      destination = const HomeScreen();
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppTheme.dangerColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  String _translateFirebaseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'wrong-password':
      case 'invalid-credential': return 'كلمة المرور غير صحيحة';
      case 'user-not-found': return 'البريد الإلكتروني غير مسجل';
      case 'too-many-requests': return 'محاولات كثيرة. انتظر قليلاً';
      case 'network-request-failed': return 'لا يوجد اتصال بالإنترنت';
      default: return e.message ?? 'خطأ في تسجيل الدخول';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [const Color(0xFF1A1A2E), const Color(0xFF16213E)]
                : [const Color(0xFFF8F9FF), const Color(0xFFEEF2FF)],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 32),

                  // ── الشعار ──
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Image.asset('assets/images/logo.png', height: 90),
                    ),
                  ),
                  const SizedBox(height: 24),

                  Text(
                    'مرحباً بك 👋',
                    style: theme.textTheme.displayLarge?.copyWith(fontSize: 28),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'سجّل دخولك للمتابعة',
                    style: TextStyle(color: AppTheme.subTextColor, fontSize: 15),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 36),

                  // ── حقل البريد الإلكتروني ──
                  _buildTextField(
                    controller: _emailController,
                    label: 'البريد الإلكتروني',
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),

                  // ── حقل كلمة المرور ──
                  _buildTextField(
                    controller: _passwordController,
                    label: 'كلمة المرور',
                    icon: Icons.lock_outline,
                    obscure: _obscurePassword,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: Colors.grey,
                      ),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),

                  // ── نسيت كلمة المرور ──
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
                      child: const Text('نسيت كلمة المرور؟',
                          style: TextStyle(color: AppTheme.primaryColor, fontSize: 13)),
                    ),
                  ),
                  const SizedBox(height: 4),

                  // ── زر تسجيل الدخول ──
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        colors: [AppTheme.primaryColor, Color(0xFFE84040)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryColor.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 22, height: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : const Text('تسجيل الدخول',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── فاصل أو ──
                  Row(
                    children: [
                      Expanded(child: Divider(color: Colors.grey.withValues(alpha: 0.4))),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text('أو', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
                      ),
                      Expanded(child: Divider(color: Colors.grey.withValues(alpha: 0.4))),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── تسجيل الدخول بـ Google ──
                  OutlinedButton(
                    onPressed: _isGoogleLoading ? null : _handleGoogleSignIn,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      side: BorderSide(color: Colors.grey.withValues(alpha: 0.4)),
                    ),
                    child: _isGoogleLoading
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                        : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            // Google logo using SVG-safe PNG
                            Container(
                              width: 22, height: 22,
                              decoration: const BoxDecoration(
                                image: DecorationImage(
                                  image: NetworkImage('https://lh3.googleusercontent.com/COxitqgJr1sJnIDe8-jiKhxDx1FrYbtRHKJ9z_hELisAlapwE9LUYhen8tzsDHkDpY=w2400'),
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Text('الدخول بحساب Google',
                                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                          ]),
                  ),

                  // ── البصمة والوجه ──
                  if (_isBiometricsAvailable) ...[
                    const SizedBox(height: 28),
                    const Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Text('دخول سريع', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_isBiometricsAvailable)
                          _buildBiometricButton(
                            icon: _isFaceAvailable && !_isFingerprintAvailable 
                                ? Icons.face_retouching_natural 
                                : Icons.fingerprint,
                            label: _isFaceAvailable && _isFingerprintAvailable 
                                ? 'الدخول الحيوي (بصمة / وجه)' 
                                : (_isFaceAvailable ? 'التعرف على الوجه' : 'بصمة الإصبع'),
                            color: AppTheme.accentColor,
                            onTap: _handleBiometricAuth,
                          ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 36),

                  // ── إنشاء حساب ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('ليس لديك حساب؟', style: TextStyle(color: AppTheme.subTextColor)),
                      TextButton(
                        onPressed: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const SignupScreen())),
                        child: const Text('إنشاء حساب جديد',
                            style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscure = false,
    Widget? suffixIcon,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscure,
      style: const TextStyle(fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 22),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Theme.of(context).cardColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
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

  Widget _buildBiometricButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Icon(icon, size: 34, color: color),
          ),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
