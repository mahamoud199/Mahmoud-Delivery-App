// ============================================================
// نماذج البيانات الرئيسية للتطبيق (App Models)
// يحتوي على جميع كلاسات النماذج المستخدمة في التطبيق:
// المستخدم، المطعم، المنتج، الطلب، الرسائل، التقييمات، والمزيد
// ============================================================

/// أدوار المستخدمين في التطبيق
/// customer = عميل عادي، admin = مدير، driver = سائق توصيل
enum UserRole { customer, admin, driver }

/// نموذج المستخدم في التطبيق
/// يخزن جميع بيانات المستخدم الأساسية ومعلومات المحفظة ونقاط الولاء
class AppUser {
  final String id;              // المعرف الفريد للمستخدم
  final String fullName;        // الاسم الكامل
  final String email;           // البريد الإلكتروني
  final String phone;           // رقم الهاتف
  final UserRole role;          // دور المستخدم (عميل/مدير/سائق)
  final String? securityQuestion; // سؤال الأمان لاستعادة الحساب
  final String? securityAnswer;   // إجابة سؤال الأمان
  final double walletBalance;   // رصيد المحفظة الرقمية
  final int loyaltyPoints;      // نقاط الولاء المتراكمة

  AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    this.role = UserRole.customer,   // افتراضي: عميل
    this.securityQuestion,
    this.securityAnswer,
    this.walletBalance = 0.0,        // رصيد ابتدائي = صفر
    this.loyaltyPoints = 0,          // نقاط ابتدائية = صفر
  });

  /// تحويل كائن المستخدم إلى خريطة لحفظه في قاعدة البيانات
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
      'phone': phone,
      'role': role.name,              // تخزين اسم الدور كنص
      'security_question': securityQuestion,
      'security_answer': securityAnswer,
      'wallet_balance': walletBalance,
      'loyalty_points': loyaltyPoints,
    };
  }

  /// إنشاء كائن مستخدم من خريطة قادمة من قاعدة البيانات
  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'],
      fullName: map['full_name'],
      email: map['email'],
      phone: map['phone'],
      // البحث عن الدور المناسب، والعودة للعميل إذا لم يُوجد
      role: UserRole.values.firstWhere((e) => e.name == map['role'], orElse: () => UserRole.customer),
      securityQuestion: map['security_question'],
      securityAnswer: map['security_answer'],
      walletBalance: map['wallet_balance']?.toDouble() ?? 0.0,
      loyaltyPoints: map['loyalty_points']?.toInt() ?? 0,
    );
  }
}

/// نموذج المطعم/المتجر
/// يمثل أي مزود خدمة في التطبيق (مطعم، صيدلية، بقالة)
class Restaurant {
  final String id;           // المعرف الفريد
  final String name;         // اسم المطعم/المتجر
  final String category;     // التصنيف (مطاعم، صيدليات، بقالة)
  final String rating;       // التقييم (من 5)
  final String deliveryTime; // وقت التوصيل التقديري
  final String deliveryFee;  // رسوم التوصيل
  final String imageUrl;     // رابط صورة المطعم

  Restaurant({
    required this.id,
    required this.name,
    required this.category,
    required this.rating,
    required this.deliveryTime,
    required this.deliveryFee,
    required this.imageUrl,
  });

  /// تحويل إلى خريطة للحفظ في قاعدة البيانات
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'rating': rating,
      'delivery_time': deliveryTime,
      'delivery_fee': deliveryFee,
      'image_url': imageUrl,
    };
  }

  /// إنشاء من خريطة قادمة من قاعدة البيانات
  factory Restaurant.fromMap(Map<String, dynamic> map) {
    return Restaurant(
      id: map['id'],
      name: map['name'],
      category: map['category'],
      rating: map['rating'],
      deliveryTime: map['delivery_time'],
      deliveryFee: map['delivery_fee'],
      imageUrl: map['image_url'],
    );
  }
}

/// نموذج المنتج/الصنف
/// يمثل عنصراً واحداً في قائمة مطعم أو متجر
class Product {
  final String id;           // المعرف الفريد
  final String restaurantId; // معرف المطعم المالك لهذا المنتج
  final String name;         // اسم المنتج
  final String description;  // وصف المنتج
  final double price;        // سعر المنتج
  final String imageUrl;     // رابط صورة المنتج

  Product({
    required this.id,
    required this.restaurantId,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
  });

  /// تحويل إلى خريطة للحفظ في قاعدة البيانات
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'restaurant_id': restaurantId,
      'name': name,
      'description': description,
      'price': price,
      'image_url': imageUrl,
    };
  }

  /// إنشاء من خريطة قادمة من قاعدة البيانات
  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'],
      restaurantId: map['restaurant_id'],
      name: map['name'],
      description: map['description'],
      price: map['price']?.toDouble() ?? 0.0,
      imageUrl: map['image_url'],
    );
  }
}

/// نموذج عنصر الطلب
/// يمثل منتجاً واحداً ضمن طلب معين مع كميته وسعره
class OrderItem {
  final String productId;    // معرف المنتج
  final String productName;  // اسم المنتج عند الطلب (لتوثيق السجل)
  final int quantity;        // الكمية المطلوبة
  final double price;        // السعر عند الطلب

  OrderItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.price,
  });

  /// تحويل إلى خريطة
  Map<String, dynamic> toMap() {
    return {
      'product_id': productId,
      'product_name': productName,
      'quantity': quantity,
      'price': price,
    };
  }
}

/// نموذج الطلب الكامل
/// يتتبع حالة الطلب من لحظة إنشائه حتى التسليم
class Order {
  final String id;               // المعرف الفريد للطلب
  final String userId;           // معرف العميل
  final String restaurantId;     // معرف المطعم
  final List<OrderItem> items;   // قائمة عناصر الطلب
  final double totalAmount;      // المبلغ الإجمالي
  final String status;           // حالة الطلب: 'pending'=بانتظار، 'preparing'=يُحضَّر، 'out_for_delivery'=في الطريق، 'delivered'=تم التسليم
  final DateTime createdAt;      // وقت إنشاء الطلب

  Order({
    required this.id,
    required this.userId,
    required this.restaurantId,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
  });

  /// تحويل إلى خريطة للحفظ في قاعدة البيانات
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'restaurant_id': restaurantId,
      'total_amount': totalAmount,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

/// نموذج رسالة الدردشة
/// يمثل رسالة واحدة في المحادثة بين العميل والسائق
class ChatMessage {
  final String id;         // المعرف الفريد للرسالة
  final String orderId;    // معرف الطلب المرتبطة به المحادثة
  final String senderId;   // معرف المرسل (عميل أو سائق)
  final String text;       // نص الرسالة
  final DateTime timestamp; // وقت إرسال الرسالة

  ChatMessage({
    required this.id,
    required this.orderId,
    required this.senderId,
    required this.text,
    required this.timestamp,
  });

  /// تحويل إلى خريطة
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'order_id': orderId,
      'sender_id': senderId,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  /// إنشاء من خريطة قادمة من قاعدة البيانات
  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id'],
      orderId: map['order_id'],
      senderId: map['sender_id'],
      text: map['text'],
      timestamp: DateTime.parse(map['timestamp']),
    );
  }
}

/// نموذج تقييم المطعم
/// يحتوي على تقييم وتعليق العميل بعد استلام طلبه
class Review {
  final String id;           // المعرف الفريد للتقييم
  final String userId;       // معرف المستخدم المقيِّم
  final String restaurantId; // معرف المطعم المقيَّم
  final double rating;       // التقييم من 1 إلى 5
  final String comment;      // التعليق النصي
  final DateTime createdAt;  // وقت إنشاء التقييم

  Review({
    required this.id,
    required this.userId,
    required this.restaurantId,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  /// تحويل إلى خريطة
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'restaurant_id': restaurantId,
      'rating': rating,
      'comment': comment,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// إنشاء من خريطة
  factory Review.fromMap(Map<String, dynamic> map) {
    return Review(
      id: map['id'],
      userId: map['user_id'],
      restaurantId: map['restaurant_id'],
      rating: map['rating']?.toDouble() ?? 0.0,
      comment: map['comment'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }
}

/// نموذج بانر العروض الإعلانية
/// يمثل صورة عرض ترويجي في الشريط الدوار بالصفحة الرئيسية
class BannerOffer {
  final String id;       // المعرف الفريد
  final String title;    // عنوان العرض
  final String imageUrl; // رابط صورة البانر

  BannerOffer({
    required this.id,
    required this.title,
    required this.imageUrl,
  });

  /// تحويل إلى خريطة
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'image_url': imageUrl,
    };
  }

  /// إنشاء من خريطة
  factory BannerOffer.fromMap(Map<String, dynamic> map) {
    return BannerOffer(
      id: map['id'],
      title: map['title'],
      imageUrl: map['image_url'],
    );
  }
}

/// عرض ترويجي يُدار من لوحة الإدارة
/// يظهر في قسم العروض مع تدرج لوني وعداد تنازلي
class AppOffer {
  final String id;              // المعرف الفريد
  final String title;           // عنوان العرض
  final String subtitle;        // وصف العرض
  final String countdown;       // نص العداد التنازلي (مثل: "ينتهي بعد ساعتين")
  final String gradientColors;  // ألوان التدرج بصيغة "0xFFFF6B35,0xFFFF3B6A"
  final bool isActive;          // هل العرض نشط؟

  AppOffer({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.countdown,
    required this.gradientColors,
    this.isActive = true, // نشط افتراضياً
  });

  /// تحويل إلى خريطة (is_active يُخزَّن كـ 1/0)
  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'countdown': countdown,
    'gradient_colors': gradientColors,
    'is_active': isActive ? 1 : 0,
  };

  /// إنشاء من خريطة مع قيم افتراضية آمنة
  factory AppOffer.fromMap(Map<String, dynamic> map) => AppOffer(
    id: map['id']?.toString() ?? '',
    title: map['title']?.toString() ?? '',
    subtitle: map['subtitle']?.toString() ?? '',
    countdown: map['countdown']?.toString() ?? '',
    gradientColors: map['gradient_colors']?.toString() ?? '0xFFFF6B35,0xFFFF3B6A',
    isActive: (map['is_active'] as int? ?? 1) == 1,
  );
}

/// كوبون خصم يُدار من لوحة الإدارة
/// يحتوي على كود الخصم ونسبته ولون مخصص للعرض
class AppCoupon {
  final String id;       // المعرف الفريد
  final String code;     // كود الخصم (مثل: SAVE20)
  final String discount; // قيمة الخصم (مثل: "20%" أو "15 جنيه")
  final String color;    // لون البطاقة بصيغة hex (مثل: "0xFFFF6B35")
  final bool isActive;   // هل الكوبون نشط؟

  AppCoupon({
    required this.id,
    required this.code,
    required this.discount,
    required this.color,
    this.isActive = true,
  });

  /// تحويل إلى خريطة
  Map<String, dynamic> toMap() => {
    'id': id,
    'code': code,
    'discount': discount,
    'color': color,
    'is_active': isActive ? 1 : 0,
  };

  /// إنشاء من خريطة
  factory AppCoupon.fromMap(Map<String, dynamic> map) => AppCoupon(
    id: map['id']?.toString() ?? '',
    code: map['code']?.toString() ?? '',
    discount: map['discount']?.toString() ?? '',
    color: map['color']?.toString() ?? '0xFFFF6B35',
    isActive: (map['is_active'] as int? ?? 1) == 1,
  );
}

/// درجات مكافآت أداء السائق
/// gold=ذهبي، silver=فضي، bronze=برونزي، warning=تحذير، none=بدون
enum RewardTier { gold, silver, bronze, warning, none }

/// نموذج أداء السائق — نظام تقييم ومكافآت
/// يحتسب درجة الأداء ومستوى المكافأة بناءً على عدة مؤشرات
class DriverPerformance {
  final String driverId;           // معرف السائق
  final String driverName;         // اسم السائق
  final double avgDeliveryMinutes; // متوسط وقت التوصيل بالدقائق
  final double customerRating;     // متوسط تقييم العملاء (من 5)
  final int completedOrders;       // عدد الطلبات المكتملة
  final double performanceScore;   // درجة الأداء الإجمالية (من 100)
  final RewardTier rewardTier;     // مستوى المكافأة
  final double rewardAmount;       // قيمة المكافأة المالية
  final int totalCancelledOrders;  // عدد الطلبات الملغاة
  final double onTimePercentage;   // نسبة التوصيل في الوقت المحدد

  DriverPerformance({
    required this.driverId,
    required this.driverName,
    required this.avgDeliveryMinutes,
    required this.customerRating,
    required this.completedOrders,
    required this.performanceScore,
    required this.rewardTier,
    required this.rewardAmount,
    this.totalCancelledOrders = 0,
    this.onTimePercentage = 95.0, // افتراضي: 95%
  });

  /// تحويل إلى خريطة
  Map<String, dynamic> toMap() => {
    'driver_id': driverId,
    'driver_name': driverName,
    'avg_delivery_minutes': avgDeliveryMinutes,
    'customer_rating': customerRating,
    'completed_orders': completedOrders,
    'performance_score': performanceScore,
    'reward_tier': rewardTier.name,
    'reward_amount': rewardAmount,
    'total_cancelled_orders': totalCancelledOrders,
    'on_time_percentage': onTimePercentage,
  };

  /// إنشاء من خريطة مع احتساب مستوى المكافأة تلقائياً بناءً على درجة الأداء:
  /// 90+ = ذهبي (500 جنيه)، 75+ = فضي (300 جنيه)، 60+ = برونزي (100 جنيه)، أقل = تحذير
  factory DriverPerformance.fromMap(Map<String, dynamic> map) {
    final score = map['performance_score']?.toDouble() ?? 0.0;
    RewardTier tier;
    double reward;
    if (score >= 90) {
      tier = RewardTier.gold;     // ممتاز - مكافأة ذهبية
      reward = 500.0;
    } else if (score >= 75) {
      tier = RewardTier.silver;   // جيد جداً - مكافأة فضية
      reward = 300.0;
    } else if (score >= 60) {
      tier = RewardTier.bronze;   // جيد - مكافأة برونزية
      reward = 100.0;
    } else {
      tier = RewardTier.warning;  // يحتاج تحسين - بدون مكافأة
      reward = 0.0;
    }
    return DriverPerformance(
      driverId: map['driver_id']?.toString() ?? '',
      driverName: map['driver_name']?.toString() ?? '',
      avgDeliveryMinutes: map['avg_delivery_minutes']?.toDouble() ?? 0.0,
      customerRating: map['customer_rating']?.toDouble() ?? 0.0,
      completedOrders: map['completed_orders']?.toInt() ?? 0,
      performanceScore: score,
      rewardTier: tier,
      rewardAmount: reward,
      totalCancelledOrders: map['total_cancelled_orders']?.toInt() ?? 0,
      onTimePercentage: map['on_time_percentage']?.toDouble() ?? 95.0,
    );
  }
}

/// موقع طلب — يُستخدم للخريطة الحرارية في لوحة الإدارة
/// يمثل منطقة جغرافية مع إحصاءات طلباتها
class OrderLocation {
  final String id;          // المعرف الفريد
  final String areaName;    // اسم المنطقة (حي/شارع)
  final double latitude;    // خط العرض
  final double longitude;   // خط الطول
  final int orderCount;     // عدد الطلبات من هذه المنطقة
  final double totalRevenue; // إجمالي الإيرادات من هذه المنطقة

  OrderLocation({
    required this.id,
    required this.areaName,
    required this.latitude,
    required this.longitude,
    required this.orderCount,
    this.totalRevenue = 0.0,
  });

  /// تحويل إلى خريطة
  Map<String, dynamic> toMap() => {
    'id': id,
    'area_name': areaName,
    'latitude': latitude,
    'longitude': longitude,
    'order_count': orderCount,
    'total_revenue': totalRevenue,
  };

  /// إنشاء من خريطة
  factory OrderLocation.fromMap(Map<String, dynamic> map) => OrderLocation(
    id: map['id']?.toString() ?? '',
    areaName: map['area_name']?.toString() ?? '',
    latitude: map['latitude']?.toDouble() ?? 0.0,
    longitude: map['longitude']?.toDouble() ?? 0.0,
    orderCount: map['order_count']?.toInt() ?? 0,
    totalRevenue: map['total_revenue']?.toDouble() ?? 0.0,
  );
}

/// بيانات المبيعات اليومية — يُستخدم في رسوم بيانية لوحة الإدارة
/// يمكن أن يمثل بيانات حقيقية أو توقعات مستقبلية
class SalesData {
  final DateTime date;       // التاريخ
  final double totalSales;   // إجمالي المبيعات بالجنيه
  final int orderCount;      // عدد الطلبات
  final bool isPrediction;   // هل هذه بيانات توقعية (AI) أم حقيقية؟

  SalesData({
    required this.date,
    required this.totalSales,
    required this.orderCount,
    this.isPrediction = false, // افتراضي: بيانات حقيقية
  });
}

/// بيانات المبيعات بالساعة — لتحليل أوقات الذروة خلال اليوم
class HourlyData {
  final int hour;           // الساعة (0-23)
  final int orderCount;     // عدد الطلبات في هذه الساعة
  final double totalAmount; // إجمالي المبيعات في هذه الساعة

  HourlyData({
    required this.hour,
    required this.orderCount,
    required this.totalAmount,
  });
}
