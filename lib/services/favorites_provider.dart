// ============================================================
// مزود المفضلة (FavoritesProvider)
// يدير قائمة المنتجات المفضلة للمستخدم
// يحفظ المفضلة بشكل دائم باستخدام SharedPreferences
// ============================================================

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// مزود حالة المفضلة
/// يحفظ معرفات المنتجات المفضلة محلياً ليتم استرجاعها عند إعادة فتح التطبيق
class FavoritesProvider extends ChangeNotifier {
  // مجموعة معرفات المنتجات المفضلة (Set لضمان عدم التكرار)
  Set<String> _favoriteProductIds = {};

  /// قائمة معرفات المنتجات المفضلة
  Set<String> get favoriteProductIds => _favoriteProductIds;

  /// عند إنشاء المزود، يتم تحميل المفضلة المحفوظة مسبقاً
  FavoritesProvider() {
    _loadFavorites();
  }

  /// تحميل قائمة المفضلة من التخزين المحلي عند بدء التطبيق
  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? favs = prefs.getStringList('favorite_products');
    if (favs != null) {
      _favoriteProductIds = favs.toSet(); // تحويل القائمة إلى مجموعة
    }
    notifyListeners();
  }

  /// التحقق مما إذا كان منتج معين في قائمة المفضلة
  bool isFavorite(String productId) {
    return _favoriteProductIds.contains(productId);
  }

  /// تبديل حالة المفضلة لمنتج معين:
  /// إذا كان في المفضلة يُزال، وإذا لم يكن يُضاف
  /// ثم يُحفظ التغيير في التخزين المحلي
  Future<void> toggleFavorite(String productId) async {
    if (_favoriteProductIds.contains(productId)) {
      _favoriteProductIds.remove(productId); // إزالة من المفضلة
    } else {
      _favoriteProductIds.add(productId);    // إضافة إلى المفضلة
    }
    notifyListeners(); // إعلام الواجهة بالتغيير

    // حفظ التغيير دائمياً في التخزين المحلي
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('favorite_products', _favoriteProductIds.toList());
  }
}
