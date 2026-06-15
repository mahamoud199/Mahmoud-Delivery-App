import 'dart:convert';
import 'package:http/http.dart' as http;

class WeatherData {
  final String description;
  final String icon;
  final double tempCelsius;
  final double windSpeed;
  final int humidity;
  final bool isBadWeather;
  final String warningMessage;

  const WeatherData({
    required this.description,
    required this.icon,
    required this.tempCelsius,
    required this.windSpeed,
    required this.humidity,
    required this.isBadWeather,
    required this.warningMessage,
  });

  String get iconUrl => 'https://openweathermap.org/img/wn/$icon@2x.png';

  String get weatherEmoji {
    if (icon.startsWith('01')) return '☀️';
    if (icon.startsWith('02') || icon.startsWith('03') || icon.startsWith('04')) return '⛅';
    if (icon.startsWith('09') || icon.startsWith('10')) return '🌧️';
    if (icon.startsWith('11')) return '⛈️';
    if (icon.startsWith('13')) return '❄️';
    if (icon.startsWith('50')) return '🌫️';
    return '🌤️';
  }
}

class WeatherService {
  // مفتاح API مجاني من OpenWeatherMap
  // يمكنك الحصول على مفتاح مجاني من: https://openweathermap.org/api
  static const String _apiKey = 'bd5e378503939ddaee76f12ad7a97608';
  static const String _baseUrl = 'https://api.openweathermap.org/data/2.5/weather';

  /// جلب بيانات الطقس بناءً على الإحداثيات
  static Future<WeatherData?> getWeather({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final url = Uri.parse(
        '$_baseUrl?lat=$latitude&lon=$longitude&appid=$_apiKey&units=metric&lang=ar',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return _parseWeather(data);
      } else {
        // إذا فشل الـ API، نرجع بيانات افتراضية
        return _getFallbackWeather();
      }
    } catch (e) {
      return _getFallbackWeather();
    }
  }

  static WeatherData _parseWeather(Map<String, dynamic> data) {
    final weather = data['weather'][0];
    final main = data['main'];
    final wind = data['wind'];

    final description = weather['description'] as String? ?? 'صافٍ';
    final icon = weather['icon'] as String? ?? '01d';
    final temp = (main['temp'] as num?)?.toDouble() ?? 30.0;
    final windSpeed = (wind['speed'] as num?)?.toDouble() ?? 0.0;
    final humidity = (main['humidity'] as num?)?.toInt() ?? 50;

    // تحديد ما إذا كان الطقس سيئاً يؤثر على التوصيل
    final isBad = _isBadWeather(icon, windSpeed, temp);
    final warning = isBad ? _getWarningMessage(icon, windSpeed) : '';

    return WeatherData(
      description: description,
      icon: icon,
      tempCelsius: temp,
      windSpeed: windSpeed,
      humidity: humidity,
      isBadWeather: isBad,
      warningMessage: warning,
    );
  }

  static bool _isBadWeather(String icon, double windSpeed, double temp) {
    // أمطار أو عواصف أو رياح شديدة أو حرارة قصوى
    if (icon.startsWith('09') || icon.startsWith('10') || icon.startsWith('11')) {
      return true;
    }
    if (windSpeed > 10) return true;
    if (temp > 45 || temp < 0) return true;
    return false;
  }

  static String _getWarningMessage(String icon, double windSpeed) {
    if (icon.startsWith('11')) {
      return '⛈️ عاصفة رعدية! قد يتأخر التوصيل لضمان سلامة المندوب.';
    }
    if (icon.startsWith('09') || icon.startsWith('10')) {
      return '🌧️ أمطار غزيرة، قد تتأخر التوصيل قليلاً. نقدر تفهمك!';
    }
    if (windSpeed > 10) {
      return '💨 رياح شديدة، المندوب يسير بحذر. شكراً لصبرك.';
    }
    return '⚠️ ظروف جوية غير مواتية، قد يتأثر وقت التوصيل.';
  }

  /// بيانات افتراضية عند فشل الـ API (طقس الخرطوم الاعتيادي)
  static WeatherData _getFallbackWeather() {
    return const WeatherData(
      description: 'صافٍ ومشمس',
      icon: '01d',
      tempCelsius: 35.0,
      windSpeed: 3.5,
      humidity: 25,
      isBadWeather: false,
      warningMessage: '',
    );
  }
}
