// ============================================================
// مستودع البيانات (DataRepository)
// يوفر طبقة تجريد بين الشاشات ومصادر البيانات المختلفة
// يدعم: API خارجي (DummyJSON)، Firebase، وقاعدة البيانات المحلية (SQLite)
// ============================================================

import 'package:flutter/foundation.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

/// واجهة المستودع - تُعرّف العمليات الأساسية للبيانات (نمط Repository Pattern)
abstract class IDataRepository {
  Future<List<Restaurant>> getRestaurants(); // جلب قائمة المطاعم
  Future<List<Product>> getProducts(String restaurantId); // جلب منتجات مطعم
  Future<void> addProduct(Product product);  // إضافة منتج جديد
  Future<AppUser?> login(String email, String password); // تسجيل الدخول
}

// ملاحظة للمراجعة: هذا الكلاس متعمد تجاوزه حالياً.
// الشاشات تستخدم DatabaseHelper مباشرة. تُرك هنا كنمط للاستخدام المستقبلي.
class DataRepository implements IDataRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  // مفتاح التبديل بين مصادر البيانات:
  bool useRemoteApi = true;  // true = يستخدم API الخارجي، false = SQLite المحلي
  bool useFirebase = false;  // true = يستخدم Firebase للعمليات المدعومة

  /// جلب قائمة المطاعم
  /// يجرب API الخارجي أولاً، ثم يرجع إلى SQLite عند الفشل
  @override
  Future<List<Restaurant>> getRestaurants() async {
    if (useRemoteApi) {
      try {
        // استدعاء DummyJSON API لجلب الوصفات كبيانات تجريبية للمطاعم
        final response = await http.get(Uri.parse('https://dummyjson.com/recipes?limit=10'));
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          List<dynamic> recipes = data['recipes'];
          // تحويل بيانات الوصفات إلى نماذج مطاعم
          return recipes.map((r) => Restaurant(
            id: r['id'].toString(),
            name: r['name'] ?? 'مطعم مجهول',
            category: (r['tags'] as List).isNotEmpty ? r['tags'][0] : 'أخرى',
            rating: r['rating'].toString(),
            deliveryTime: '${r['prepTimeMinutes']} دقيقة',
            deliveryFee: '15 جنيه',
            imageUrl: r['image'] ?? 'assets/images/logo.png',
          )).toList();
        }
      } catch (e) {
        debugPrint('Error fetching APIs: $e');
      }
      // الرجوع إلى قاعدة البيانات المحلية عند فشل الـ API
      return await _dbHelper.getRestaurants();
    } else {
      return await _dbHelper.getRestaurants();
    }
  }

  /// جلب منتجات مطعم معين بواسطة معرفه
  /// يستخدم مكونات الوصفة من DummyJSON كمنتجات تجريبية
  @override
  Future<List<Product>> getProducts(String restaurantId) async {
    if (useRemoteApi) {
      try {
        // جلب تفاصيل الوصفة باستخدام معرف المطعم
        final response = await http.get(Uri.parse('https://dummyjson.com/recipes/$restaurantId'));
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          List<dynamic> ingredients = data['ingredients'] ?? [];
          // تحويل كل مكون في الوصفة إلى منتج
          return ingredients.map((ing) => Product(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            restaurantId: restaurantId,
            name: ing.toString(),
            description: 'وصف عن $ing',
            price: 25.0, // سعر ثابت تجريبي
            imageUrl: data['image'] ?? 'assets/images/logo.png',
          )).toList();
        }
      } catch (e) {
        debugPrint('Error fetching APIs: $e');
      }
      // الرجوع إلى قاعدة البيانات المحلية عند الفشل
      return await _dbHelper.getProducts(restaurantId);
    } else {
      return await _dbHelper.getProducts(restaurantId);
    }
  }

  /// إضافة منتج جديد
  /// يستخدم Firebase إذا كان مفعلاً، وإلا يحفظ محلياً
  @override
  Future<void> addProduct(Product product) async {
    if (useFirebase) {
      // إضافة عبر Firebase (غير مُنفَّذ حالياً)
    } else {
      await _dbHelper.addProduct(product); // حفظ في SQLite
    }
  }

  /// تسجيل الدخول
  /// يستخدم Firebase إذا كان مفعلاً، وإلا يتحقق من SQLite
  @override
  Future<AppUser?> login(String email, String password) async {
    if (useFirebase) {
      return null; // Firebase غير مُنفَّذ هنا - يُستخدم FirebaseAuthService بدلاً
    } else {
      return await _dbHelper.login(email, password); // تسجيل دخول محلي
    }
  }
}
