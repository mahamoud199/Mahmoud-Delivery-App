// ============================================================
// أداة الصور الذكية (SmartImage)
// تدعم ثلاثة أنواع من الصور:
// 1. صور الشبكة (http/https) مع كاش تلقائي
// 2. صور المجلدات (assets/)
// 3. ملفات صور محلية (مسار مطلق)
// ============================================================

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

/// SmartImage - Widget ذكي لعرض الصور من مصادر متعددة
/// يتعامل تلقائياً مع نوع المصدر ويعرض placeholder أثناء التحميل
class SmartImage extends StatelessWidget {
  final String url;         // رابط أو مسار الصورة
  final double? width;      // العرض (اختياري)
  final double? height;     // الارتفاع (اختياري)
  final BoxFit fit;         // طريقة ملاءمة الصورة في الحاوية
  final Widget? placeholder; // Widget بديل مخصص (اختياري)

  const SmartImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,  // افتراضي: تغطية الحاوية بالكامل
    this.placeholder,
  });

  @override
  Widget build(BuildContext context) {
    // عرض placeholder إذا كان الرابط فارغاً
    if (url.isEmpty) {
      return _buildPlaceholder();
    }

    // صورة شبكة - مع كاش تلقائي وتأثير fade عند التحميل
    if (url.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: url,
        width: width,
        height: height,
        fit: fit,
        placeholder: (context, url) => _buildLoading(),      // مؤشر تحميل
        errorWidget: (context, url, error) => _buildErrorWidget(), // عند الخطأ
        fadeInDuration: const Duration(milliseconds: 300),    // مدة ظهور الصورة
        memCacheWidth: width?.toInt(),   // تحديد حجم الكاش في الذاكرة
        memCacheHeight: height?.toInt(),
      );
    } else if (url.startsWith('assets/')) {
      // صورة من مجلد الـ assets
      return Image.asset(
        url,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _buildErrorWidget(),
      );
    } else {
      // ملف صورة محلي من التخزين الداخلي
      return Image.file(
        File(url),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _buildErrorWidget(),
      );
    }
  }

  /// مؤشر تحميل يظهر أثناء جلب الصورة من الشبكة
  Widget _buildLoading() {
    return Container(
      width: width,
      height: height,
      color: Colors.grey[200],
      child: Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.grey[400]!),
        ),
      ),
    );
  }

  /// Widget خطأ يظهر عند فشل تحميل الصورة
  Widget _buildErrorWidget() {
    return Container(
      width: width,
      height: height,
      color: Colors.grey[100],
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.restaurant, color: Colors.grey[400], size: (height ?? 60) * 0.4),
          const SizedBox(height: 4),
          Text('لا توجد صورة', style: TextStyle(color: Colors.grey[400], fontSize: 10)),
        ],
      ),
    );
  }

  /// Widget placeholder يظهر عند عدم وجود رابط
  Widget _buildPlaceholder() {
    return placeholder ??
        Container(
          width: width,
          height: height,
          color: Colors.grey[200],
          child: Icon(Icons.image_outlined, color: Colors.grey[400]),
        );
  }
}

/// دالة مساعدة للحصول على ImageProvider مناسب بناءً على نوع الرابط
/// تُستخدم مع DecorationImage وCircleAvatar وغيرها
ImageProvider getSmartImageProvider(String url) {
  if (url.startsWith('http')) return CachedNetworkImageProvider(url); // شبكة مع كاش
  if (url.startsWith('assets/')) return AssetImage(url);              // من الـ assets
  if (url.isNotEmpty) return FileImage(File(url));                    // ملف محلي
  return const AssetImage('assets/images/logo.png');                  // صورة افتراضية
}
