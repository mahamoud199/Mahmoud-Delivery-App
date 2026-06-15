import 'dart:convert';
import 'package:http/http.dart' as http;

class CurrencyRate {
  final String code;
  final String name;
  final String flag;
  final double rateFromUSD;

  const CurrencyRate({
    required this.code,
    required this.name,
    required this.flag,
    required this.rateFromUSD,
  });
}

class CurrencyService {
  // ExchangeRate-API مجاني (لا يحتاج مفتاح للطلبات الأساسية)
  static const String _baseUrl = 'https://open.er-api.com/v6/latest/USD';

  // العملات المدعومة في التطبيق
  static const List<Map<String, String>> _supportedCurrencies = [
    {'code': 'SDG', 'name': 'جنيه سوداني', 'flag': '🇸🇩'},
    {'code': 'USD', 'name': 'دولار أمريكي', 'flag': '🇺🇸'},
    {'code': 'EUR', 'name': 'يورو', 'flag': '🇪🇺'},
    {'code': 'SAR', 'name': 'ريال سعودي', 'flag': '🇸🇦'},
    {'code': 'AED', 'name': 'درهم إماراتي', 'flag': '🇦🇪'},
    {'code': 'EGP', 'name': 'جنيه مصري', 'flag': '🇪🇬'},
    {'code': 'GBP', 'name': 'جنيه إسترليني', 'flag': '🇬🇧'},
    {'code': 'TRY', 'name': 'ليرة تركية', 'flag': '🇹🇷'},
  ];

  static Map<String, double>? _cachedRates;
  static DateTime? _lastFetch;

  /// جلب أسعار الصرف الحالية
  static Future<Map<String, double>?> fetchRates() async {
    // كاش لمدة 30 دقيقة لتجنب الطلبات المتكررة
    if (_cachedRates != null && _lastFetch != null) {
      if (DateTime.now().difference(_lastFetch!).inMinutes < 30) {
        return _cachedRates;
      }
    }

    try {
      final response = await http
          .get(Uri.parse(_baseUrl))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['result'] == 'success') {
          final rates = Map<String, double>.from(
            (data['rates'] as Map).map(
              (k, v) => MapEntry(k as String, (v as num).toDouble()),
            ),
          );
          _cachedRates = rates;
          _lastFetch = DateTime.now();
          return rates;
        }
      }
    } catch (_) {}

    // أسعار افتراضية تقريبية عند فشل الـ API
    return _getFallbackRates();
  }

  /// تحويل المبلغ من عملة إلى أخرى
  static Future<double?> convert({
    required double amount,
    required String fromCurrency,
    required String toCurrency,
  }) async {
    if (fromCurrency == toCurrency) return amount;

    final rates = await fetchRates();
    if (rates == null) return null;

    // التحويل عبر الدولار كعملة وسيطة
    final fromRate = rates[fromCurrency];
    final toRate = rates[toCurrency];

    if (fromRate == null || toRate == null) return null;

    // amount / fromRate * toRate
    final inUSD = amount / fromRate;
    return inUSD * toRate;
  }

  /// الحصول على قائمة العملات المدعومة مع أسعارها الحالية
  static Future<List<CurrencyRate>> getSupportedCurrencies() async {
    final rates = await fetchRates();

    return _supportedCurrencies.map((c) {
      final code = c['code']!;
      final rateFromUSD = rates?[code] ?? _fallbackRate(code);
      return CurrencyRate(
        code: code,
        name: c['name']!,
        flag: c['flag']!,
        rateFromUSD: rateFromUSD,
      );
    }).toList();
  }

  static Map<String, double> _getFallbackRates() {
    return {
      'USD': 1.0,
      'SDG': 1850.0,  // أسعار تقريبية
      'EUR': 0.92,
      'SAR': 3.75,
      'AED': 3.67,
      'EGP': 48.5,
      'GBP': 0.79,
      'TRY': 32.5,
    };
  }

  static double _fallbackRate(String code) {
    return _getFallbackRates()[code] ?? 1.0;
  }
}
