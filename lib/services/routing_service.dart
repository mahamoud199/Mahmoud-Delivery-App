// ============================================================
// خدمة التوجيه والخرائط (RoutingService)
// توفر حساب المسارات الحقيقية بين نقطتين باستخدام OSRM API المجاني
// وتحويل العناوين النصية إلى إحداثيات جغرافية (Geocoding) عبر Nominatim
// ============================================================

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// نموذج نتيجة المسار
/// يحتوي على نقاط المسار والمسافة والوقت المتوقع
class RouteResult {
  final List<LatLng> points;      // قائمة الإحداثيات التي تشكل المسار
  final double distanceKm;        // المسافة بالكيلومترات
  final int durationMinutes;      // الوقت المتوقع بالدقائق

  const RouteResult({
    required this.points,
    required this.distanceKm,
    required this.durationMinutes,
  });
}

/// نموذج نتيجة تحويل العنوان إلى إحداثيات (Geocoding)
class GeocodingResult {
  final String displayName; // العنوان الكامل كنص
  final double latitude;    // خط العرض
  final double longitude;   // خط الطول

  const GeocodingResult({
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });
}

/// خدمة التوجيه الجغرافي
/// تستخدم APIs مجانية لا تحتاج إلى مفاتيح API
class RoutingService {
  // رابط OSRM API المجاني لحساب مسارات القيادة
  static const String _osrmBase = 'https://router.project-osrm.org/route/v1/driving';

  // رابط OpenStreetMap Nominatim لتحويل العناوين إلى إحداثيات
  static const String _nominatimBase = 'https://nominatim.openstreetmap.org';

  /// حساب مسار التوصيل الحقيقي بين نقطتين
  /// [origin] - نقطة الانطلاق (موقع المطعم/المتجر)
  /// [destination] - نقطة الوصول (موقع العميل)
  /// يرجع null إذا فشل وينتقل لمسار خط مستقيم احتياطي
  static Future<RouteResult?> getRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    try {
      // بناء رابط طلب OSRM بصيغة: الطول,العرض;الطول,العرض
      final url = Uri.parse(
        '$_osrmBase/${origin.longitude},${origin.latitude};'
        '${destination.longitude},${destination.latitude}'
        '?overview=full&geometries=geojson&steps=false',
      );

      final response = await http.get(
        url,
        headers: {'User-Agent': 'MahmoudDelivery/1.0 (mahmoud@delivery.com)'},
      ).timeout(const Duration(seconds: 10)); // انتهاء المهلة بعد 10 ثوانٍ

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        // التحقق من نجاح الاستجابة ووجود مسارات
        if (data['code'] == 'Ok' && data['routes'] != null && (data['routes'] as List).isNotEmpty) {
          return _parseRoute(data['routes'][0]); // تحليل أول مسار مقترح
        }
      }
    } catch (_) {} // تجاهل الأخطاء والرجوع إلى المسار الاحتياطي

    // مسار احتياطي (خط مستقيم) عند فشل الـ API
    return _fallbackRoute(origin, destination);
  }

  /// تحليل بيانات المسار القادمة من OSRM وتحويلها إلى RouteResult
  static RouteResult _parseRoute(Map<String, dynamic> route) {
    final distanceM = (route['distance'] as num?)?.toDouble() ?? 0.0;   // المسافة بالأمتار
    final durationS = (route['duration'] as num?)?.toDouble() ?? 0.0;   // الوقت بالثواني

    // استخراج إحداثيات نقاط المسار من geometry
    final geometry = route['geometry'] as Map<String, dynamic>?;
    final coords = geometry?['coordinates'] as List<dynamic>? ?? [];

    // تحويل الإحداثيات من [طول، عرض] إلى كائنات LatLng
    final points = coords.map((c) {
      final lng = (c[0] as num).toDouble(); // خط الطول
      final lat = (c[1] as num).toDouble(); // خط العرض
      return LatLng(lat, lng);
    }).toList();

    return RouteResult(
      points: points,
      distanceKm: distanceM / 1000,          // تحويل من أمتار إلى كيلومترات
      durationMinutes: (durationS / 60).ceil(), // تحويل من ثوانٍ إلى دقائق (تقريب للأعلى)
    );
  }

  /// إنشاء مسار احتياطي بخط مستقيم عند فشل الـ API
  static RouteResult _fallbackRoute(LatLng origin, LatLng destination) {
    final points = [origin, destination]; // خط مستقيم بين نقطتين فقط
    // حساب المسافة الفعلية بين النقطتين
    final dist = const Distance().as(LengthUnit.Kilometer, origin, destination);
    // تقدير الوقت بافتراض سرعة 30 كم/ساعة في المناطق الحضرية
    final duration = (dist / 30 * 60).ceil();

    return RouteResult(
      points: points,
      distanceKm: dist,
      durationMinutes: duration,
    );
  }

  /// تحويل عنوان نصي إلى قائمة إحداثيات جغرافية (Geocoding)
  /// يرجع قائمة بالنتائج المطابقة (حتى 5 نتائج)
  static Future<List<GeocodingResult>> geocode(String query) async {
    try {
      final url = Uri.parse(
        '$_nominatimBase/search?q=${Uri.encodeComponent(query)}'
        '&format=json&limit=5&accept-language=ar', // نتائج بالعربية
      );

      final response = await http.get(
        url,
        headers: {'User-Agent': 'MahmoudDelivery/1.0 (mahmoud@delivery.com)'},
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        // تحويل كل نتيجة إلى GeocodingResult
        return data.map((item) => GeocodingResult(
          displayName: item['display_name'] as String,
          latitude: double.parse(item['lat'] as String),
          longitude: double.parse(item['lon'] as String),
        )).toList();
      }
    } catch (_) {}
    return []; // إرجاع قائمة فارغة عند الفشل
  }

  /// عكس الـ Geocoding: تحويل إحداثيات إلى عنوان نصي (Reverse Geocoding)
  /// [lat] - خط العرض، [lng] - خط الطول
  static Future<String?> reverseGeocode(double lat, double lng) async {
    try {
      final url = Uri.parse(
        '$_nominatimBase/reverse?lat=$lat&lon=$lng&format=json&accept-language=ar',
      );

      final response = await http.get(
        url,
        headers: {'User-Agent': 'MahmoudDelivery/1.0 (mahmoud@delivery.com)'},
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['display_name'] as String?; // العنوان الكامل كنص عربي
      }
    } catch (_) {}
    return null; // إرجاع null عند الفشل
  }
}
