// ============================================================
// نموذج الطرد/الشحنة (Parcel Model)
// يمثل طرداً يُرسله مستخدم إلى وجهة معينة
// ============================================================

/// نموذج الطرد - يُستخدم في خدمة إرسال الطرود بين المستخدمين
class Parcel {
  final String id;                    // المعرف الفريد للطرد
  final String pickupLocation;        // موقع الاستلام
  final String deliveryLocation;      // موقع التسليم
  final String description;           // وصف محتويات الطرد
  final double weight;                // الوزن بالكيلوغرام
  final double estimatedPrice;        // السعر التقديري للتوصيل
  final String status;                // الحالة: pending/picked/delivered
  final DateTime createdAt;           // وقت إنشاء طلب الشحن
  final DateTime? estimatedDelivery;  // الوقت المتوقع للتسليم
  final String? deliveryPersonName;   // اسم مندوب التوصيل
  final String? deliveryPersonPhone;  // هاتف مندوب التوصيل

  Parcel({
    required this.id,
    required this.pickupLocation,
    required this.deliveryLocation,
    required this.description,
    required this.weight,
    required this.estimatedPrice,
    required this.status,
    required this.createdAt,
    this.estimatedDelivery,
    this.deliveryPersonName,
    this.deliveryPersonPhone,
  });

  /// تحويل إلى خريطة للحفظ في قاعدة البيانات
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'pickup_location': pickupLocation,
      'delivery_location': deliveryLocation,
      'description': description,
      'weight': weight,
      'estimated_price': estimatedPrice,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'estimated_delivery': estimatedDelivery?.toIso8601String(),
      'delivery_person_name': deliveryPersonName,
      'delivery_person_phone': deliveryPersonPhone,
    };
  }

  /// إنشاء من خريطة قادمة من قاعدة البيانات
  factory Parcel.fromMap(Map<String, dynamic> map) {
    return Parcel(
      id: map['id'] ?? '',
      pickupLocation: map['pickup_location'] ?? '',
      deliveryLocation: map['delivery_location'] ?? '',
      description: map['description'] ?? '',
      weight: (map['weight'] ?? 0.0).toDouble(),
      estimatedPrice: (map['estimated_price'] ?? 0.0).toDouble(),
      status: map['status'] ?? 'pending',
      createdAt: DateTime.parse(map['created_at'] ?? DateTime.now().toIso8601String()),
      estimatedDelivery: map['estimated_delivery'] != null
          ? DateTime.parse(map['estimated_delivery'])
          : null,
      deliveryPersonName: map['delivery_person_name'],
      deliveryPersonPhone: map['delivery_person_phone'],
    );
  }
}
