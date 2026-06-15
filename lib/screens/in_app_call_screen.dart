// ============================================================
// شاشة المكالمة الصوتية داخل التطبيق (In-App VoIP Call)
// تُتيح التواصل الصوتي الآمن بين العميل والسائق
// الرقم مخفي - مشفر - بدون الكشف عن بيانات الاتصال
// ============================================================

import 'package:flutter/material.dart';   // مكتبة Flutter الأساسية لبناء الواجهات
import 'package:mahmoud_delivery/theme/app_theme.dart'; // ألوان وثيم التطبيق
import 'dart:async'; // للتعامل مع العمليات غير المتزامنة والمؤقتات (Timer)
import 'dart:ui';    // لتأثير الضبابية (ImageFilter.blur) على الخلفية

/// شاشة المكالمة الصوتية الآمنة داخل التطبيق
/// [targetName] - اسم الشخص المتصل به (سائق أو عميل)
/// [role] - دور الشخص: 'driver' للسائق، 'customer' للعميل
class InAppCallScreen extends StatefulWidget {
  final String targetName; // اسم المتصَّل به
  final String role;       // الدور: 'driver' أو 'customer'

  const InAppCallScreen({super.key, required this.targetName, required this.role});

  @override
  State<InAppCallScreen> createState() => _InAppCallScreenState();
}

class _InAppCallScreenState extends State<InAppCallScreen> {
  bool _isMuted = false;       // هل الميكروفون مكتوم؟
  bool _isSpeaker = false;     // هل السبيكر مفعل؟
  int _secondsElapsed = 0;     // عداد ثواني المكالمة
  Timer? _timer;               // مؤقت لتحديث عداد الوقت
  bool _isConnected = false;   // هل تم الاتصال؟ (بعد 3 ثوانٍ رنين)

  @override
  void initState() {
    super.initState();
    // محاكاة مرحلة رنين الهاتف قبل الرد (3 ثوانٍ)
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _isConnected = true; // تم الاتصال - بدء عداد الوقت
        });
        _startTimer();
      }
    });
  }

  /// بدء مؤقت لتحديث عداد وقت المكالمة كل ثانية
  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _secondsElapsed++; // زيادة العداد بثانية واحدة
        });
      }
    });
  }

  /// تنسيق الوقت المنقضي بصيغة MM:SS (دقائق:ثواني)
  String get _formattedTime {
    final minutes = (_secondsElapsed / 60).floor().toString().padLeft(2, '0');
    final seconds = (_secondsElapsed % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _timer?.cancel(); // إلغاء المؤقت عند إغلاق الشاشة لتجنب تسرب الذاكرة
    super.dispose();
  }

  /// إنهاء المكالمة والعودة للشاشة السابقة مع إشعار للمستخدم
  void _endCall() {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم إنهاء المكالمة الآمنة 🔒')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E2C), // خلفية داكنة بنفسجية للمكالمة
      body: Stack(
        children: [
          // طبقة الخلفية الضبابية - تعطي مظهراً ضبابياً احترافياً (Glassmorphism)
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 50, sigmaY: 50), // شدة الضبابية
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryColor.withValues(alpha: 0.2), // برتقالي شفاف
                      Colors.black87,                                // أسود شبه معتم
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // ── رأس الشاشة: شارة أمان المكالمة ──
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lock_outline, color: Colors.greenAccent, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'مكالمة آمنة (VoIP مشفر) - رقمك مخفي',
                        style: TextStyle(color: Colors.greenAccent.withValues(alpha: 0.8), fontSize: 12),
                      ),
                    ],
                  ),
                ),

                // ── منتصف الشاشة: صورة واسم المتصل به ──
                Column(
                  children: [
                    // صورة دائرية للمتصل مع هالة توهج برتقالية
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white24, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryColor.withValues(alpha: 0.3),
                            blurRadius: 30,
                            spreadRadius: 10,
                          ),
                        ],
                        image: const DecorationImage(
                          image: NetworkImage('https://images.unsplash.com/photo-1599566150163-29194dcaad36?auto=format&fit=crop&w=200&q=80'),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // اسم المتصل به
                    Text(
                      widget.targetName,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // وصف دور المتصل به
                    Text(
                      widget.role == 'driver' ? 'المندوب الخاص بطلبك' : 'العميل',
                      style: const TextStyle(fontSize: 16, color: Colors.white70),
                    ),
                    const SizedBox(height: 16),
                    // عداد وقت المكالمة أو "جاري الاتصال..."
                    Text(
                      _isConnected ? _formattedTime : 'جاري الاتصال...',
                      style: TextStyle(
                        fontSize: _isConnected ? 20 : 16,
                        fontWeight: _isConnected ? FontWeight.w500 : FontWeight.normal,
                        color: _isConnected ? Colors.white : Colors.white54,
                      ),
                    ),
                  ],
                ),

                // ── أسفل الشاشة: أزرار التحكم بالمكالمة ──
                Padding(
                  padding: const EdgeInsets.only(bottom: 50.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // زر كتم/تشغيل الميكروفون
                      _buildControlButton(
                        icon: _isMuted ? Icons.mic_off : Icons.mic,
                        isActive: _isMuted,
                        onTap: () => setState(() => _isMuted = !_isMuted),
                      ),

                      // زر إنهاء المكالمة (أحمر كبير)
                      GestureDetector(
                        onTap: _endCall,
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: const BoxDecoration(
                            color: Colors.redAccent,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: Colors.redAccent, blurRadius: 20, spreadRadius: 2),
                            ],
                          ),
                          child: const Icon(Icons.call_end, color: Colors.white, size: 36),
                        ),
                      ),

                      // زر تفعيل/إيقاف السبيكر
                      _buildControlButton(
                        icon: _isSpeaker ? Icons.volume_up : Icons.volume_down,
                        isActive: _isSpeaker,
                        onTap: () => setState(() => _isSpeaker = !_isSpeaker),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// بناء زر تحكم دائري (كتم/سبيكر)
  /// [isActive] يحدد لون الزر: أبيض=مفعل، شفاف=غير مفعل
  Widget _buildControlButton({required IconData icon, required bool isActive, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.white24,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: isActive ? Colors.black87 : Colors.white,
          size: 28,
        ),
      ),
    );
  }
}
