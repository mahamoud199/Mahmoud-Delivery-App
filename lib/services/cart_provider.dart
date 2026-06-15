// ============================================================
// مزود سلة التسوق (CartProvider)
// يدير حالة سلة التسوق باستخدام نمط Provider
// يتتبع العناصر المضافة والكميات والمبلغ الإجمالي
// ============================================================

import 'package:flutter/material.dart';

/// نموذج عنصر سلة التسوق
/// يمثل منتجاً واحداً داخل السلة مع كميته
class CartItem {
  final String id;           // معرف المنتج الفريد
  final String name;         // اسم المنتج
  final String restaurant;   // اسم المطعم/المتجر المصدر
  final double price;        // سعر الوحدة الواحدة
  final String imagePath;    // مسار صورة المنتج
  int quantity;              // الكمية المطلوبة (قابلة للتعديل)

  CartItem({
    required this.id,
    required this.name,
    required this.restaurant,
    required this.price,
    required this.imagePath,
    this.quantity = 1,       // الكمية الافتراضية = 1
  });
}

/// مزود حالة سلة التسوق
/// يرث من ChangeNotifier لإعلام الواجهة بأي تغييرات
class CartProvider extends ChangeNotifier {
  // خريطة تخزن عناصر السلة: مفتاحها معرف المنتج
  final Map<String, CartItem> _items = {};

  /// الحصول على نسخة من عناصر السلة (نسخة للحماية من التعديل المباشر)
  Map<String, CartItem> get items => {..._items};

  /// عدد المنتجات المختلفة في السلة (ليس إجمالي الكميات)
  int get itemCount => _items.length;

  /// حساب المبلغ الإجمالي لجميع عناصر السلة
  double get totalAmount {
    var total = 0.0;
    _items.forEach((key, item) {
      total += item.price * item.quantity; // السعر × الكمية
    });
    return total;
  }

  /// إضافة منتج إلى السلة
  /// إذا كان المنتج موجوداً مسبقاً، تزيد كميته بمقدار 1
  /// إذا كان منتجاً جديداً، يُضاف بكمية 1
  void addItem(String productId, String name, double price, String restaurant, String imagePath) {
    if (_items.containsKey(productId)) {
      // المنتج موجود مسبقاً - زيادة الكمية
      _items.update(
        productId,
        (existing) => CartItem(
          id: existing.id,
          name: existing.name,
          restaurant: existing.restaurant,
          price: existing.price,
          imagePath: existing.imagePath,
          quantity: existing.quantity + 1, // زيادة الكمية بواحد
        ),
      );
    } else {
      // منتج جديد - إضافته إلى السلة
      _items.putIfAbsent(
        productId,
        () => CartItem(
          id: productId,
          name: name,
          restaurant: restaurant,
          price: price,
          imagePath: imagePath,
        ),
      );
    }
    notifyListeners(); // إعلام الواجهة بالتغيير
  }

  /// حذف منتج بالكامل من السلة بغض النظر عن كميته
  void removeItem(String productId) {
    _items.remove(productId);
    notifyListeners();
  }

  /// تقليل كمية منتج بمقدار 1
  /// إذا وصلت الكمية إلى 0، يُحذف المنتج من السلة تلقائياً
  void removeSingleItem(String productId) {
    if (!_items.containsKey(productId)) return;

    if (_items[productId]!.quantity > 1) {
      // تقليل الكمية بواحد
      _items.update(
        productId,
        (existing) => CartItem(
          id: existing.id,
          name: existing.name,
          restaurant: existing.restaurant,
          price: existing.price,
          imagePath: existing.imagePath,
          quantity: existing.quantity - 1,
        ),
      );
    } else {
      // الكمية = 1، نحذف المنتج بالكامل
      _items.remove(productId);
    }
    notifyListeners();
  }

  /// تفريغ السلة بالكامل
  void clear() {
    _items.clear();
    notifyListeners();
  }
}
