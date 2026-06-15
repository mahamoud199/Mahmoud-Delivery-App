// ============================================================
// شاشة سلة المشتريات (Cart Screen)
// تعرض المنتجات المضافة إلى السلة مع إمكانية التعديل
// تُحسب الإجمالي تلقائياً وتوفر زر المتابعة للدفع
// ============================================================

import 'package:flutter/material.dart';                          // مكتبة Flutter الأساسية
import 'package:provider/provider.dart';                         // مكتبة Provider للوصول إلى CartProvider
import 'package:mahmoud_delivery/theme/app_theme.dart';          // ألوان وثيم التطبيق
import 'package:mahmoud_delivery/services/cart_provider.dart';   // مزود حالة السلة (CartProvider وCartItem)
import 'package:mahmoud_delivery/screens/checkout_screen.dart';  // شاشة إتمام الطلب والدفع
import 'package:mahmoud_delivery/utils/smart_image.dart';        // أداة عرض الصور من مصادر متعددة

/// شاشة سلة المشتريات - StatelessWidget تعتمد على Consumer لإعادة البناء
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('سلة المشتريات'),
        centerTitle: true,
        elevation: 0,
        actions: [
          // زر تفريغ السلة بالكامل
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.dangerColor),
            onPressed: () {
              // الوصول للـ CartProvider بدون الاستماع (listen: false) لأن الإجراء فوري
              Provider.of<CartProvider>(context, listen: false).clear();
            },
          ),
        ],
      ),
      // Consumer يستمع لتغييرات CartProvider ويُعيد بناء الواجهة تلقائياً
      body: Consumer<CartProvider>(
        builder: (context, cart, child) {
          // حالة السلة الفارغة
          if (cart.items.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_cart_outlined, size: 80, color: Colors.grey.withValues(alpha: 0.5)),
                  const SizedBox(height: 16),
                  const Text('السلة فارغة', style: TextStyle(fontSize: 18, color: AppTheme.subTextColor)),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context), // العودة للتسوق
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('تصفح المنتجات', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          }

          // السلة تحتوي على منتجات
          return Column(
            children: [
              // قائمة عناصر السلة قابلة للتمرير
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  physics: const BouncingScrollPhysics(), // تأثير ارتداد عند التمرير
                  itemCount: cart.items.length,
                  itemBuilder: (context, index) {
                    final item = cart.items.values.toList()[index];
                    return _CartItemWidget(item: item); // Widget لكل عنصر
                  },
                ),
              ),
              // ── شريط الإجمالي وزر الدفع في الأسفل ──
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                  boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 20, offset: Offset(0, -5))],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('الإجمالي:', style: TextStyle(fontSize: 18, color: AppTheme.subTextColor)),
                        // إجمالي السلة محسوب تلقائياً من CartProvider
                        Text('${cart.totalAmount.toStringAsFixed(2)} ج.س',
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // زر متابعة الدفع - ينقل لشاشة الـ Checkout
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => CheckoutScreen(totalAmount: cart.totalAmount),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Text('متابعة الدفع', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Widget خاص لعرض عنصر واحد في سلة المشتريات
/// يعرض الصورة والاسم والسعر مع أزرار زيادة/تقليل الكمية
class _CartItemWidget extends StatelessWidget {
  final CartItem item; // عنصر السلة الواحد

  const _CartItemWidget({required this.item});

  @override
  Widget build(BuildContext context) {
    // الوصول للـ CartProvider بدون استماع (listen: false) لأن الأزرار تُعدّل السلة فقط
    final cart = Provider.of<CartProvider>(context, listen: false);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          // صورة المنتج مع تدوير الزاوية
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(right: Radius.circular(16)),
            child: Image(
              image: getSmartImageProvider(item.imagePath),
              width: 100,
              height: 100,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 100,
                height: 100,
                color: Colors.grey[200],
                child: const Icon(Icons.fastfood, color: Colors.grey),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // اسم المنتج والمطعم والسعر
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(item.restaurant, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
                const SizedBox(height: 8),
                Text('${item.price.toStringAsFixed(0)} ج.س',
                    style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          // أزرار التحكم بالكمية (زيادة - الكمية - تقليل)
          Column(
            children: [
              IconButton(
                icon: const Icon(Icons.add_circle_outline, color: AppTheme.primaryColor),
                onPressed: () => cart.addItem(item.id, item.name, item.price, item.restaurant, item.imagePath),
              ),
              Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, color: AppTheme.dangerColor),
                onPressed: () => cart.removeSingleItem(item.id), // تقليل بواحد أو حذف عند الصفر
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}
