import 'dart:math';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:latlong2/latlong.dart';

/// ══════════════════════════════════════════════════════════════
///  خدمة الذكاء الاصطناعي — AI & Machine Learning Service
/// ══════════════════════════════════════════════════════════════
class AIService {
  static final AIService _instance = AIService._internal();
  factory AIService() => _instance;
  AIService._internal();

  final DatabaseHelper _db = DatabaseHelper();
  final Distance _distCalc = const Distance();

  // ═══════════════════════════════════════════════════════════════
  //  1. نظام التوصيات الذكي (Smart Recommendation System)
  // ═══════════════════════════════════════════════════════════════

  /// يقترح منتجات بناءً على: سجل الطلبات + الوقت + التفضيلات
  Future<List<Product>> getSmartRecommendations(String userId, {int limit = 6}) async {
    try {
      final hour = DateTime.now().hour;
      final allProducts = <Product>[];
      final restaurants = await _db.getRestaurants();
      for (var r in restaurants) {
        allProducts.addAll(await _db.getProducts(r.id));
      }
      if (allProducts.isEmpty) return [];

      // Score each product
      final scored = <_ScoredItem>[];
      final userOrders = await _db.getUserOrders(userId);
      final orderedResIds = userOrders.map((o) => o.restaurantId).toSet();

      for (var p in allProducts) {
        double score = 50; // base

        // Time-based scoring
        if (hour >= 6 && hour < 11) {
          // Breakfast
          if (_isBreakfast(p.name)) score += 30;
        } else if (hour >= 11 && hour < 15) {
          // Lunch
          if (_isMainMeal(p.name)) score += 25;
        } else if (hour >= 18 && hour < 22) {
          // Dinner
          if (_isMainMeal(p.name)) score += 20;
          if (_isDessert(p.name)) score += 10;
        } else if (hour >= 22 || hour < 6) {
          // Late night
          if (_isDessert(p.name) || _isDrink(p.name)) score += 15;
        }

        // History-based: boost restaurants user ordered from before
        if (orderedResIds.contains(p.restaurantId)) score += 20;

        // Price-based: mid-range products score higher (popular range)
        if (p.price >= 20 && p.price <= 80) score += 10;

        // Variety: slight random factor for discovery
        score += Random().nextDouble() * 15;

        scored.add(_ScoredItem(product: p, score: score));
      }

      scored.sort((a, b) => b.score.compareTo(a.score));
      return scored.take(limit).map((s) => s.product).toList();
    } catch (e) {
      return [];
    }
  }

  /// سبب التوصية (للعرض في الواجهة)
  String getRecommendationReason(Product p) {
    final hour = DateTime.now().hour;
    if (hour >= 6 && hour < 11 && _isBreakfast(p.name)) return '☀️ مناسب لوقت الفطور';
    if (hour >= 11 && hour < 15 && _isMainMeal(p.name)) return '🍽️ وجبة غداء مثالية';
    if (hour >= 18 && hour < 22) return '🌙 اختيار رائع للعشاء';
    if (_isDessert(p.name)) return '🍰 الأكثر طلباً في الحلويات';
    if (_isDrink(p.name)) return '🥤 منعش ولذيذ';
    if (p.price <= 30) return '💰 سعر مناسب وجودة عالية';
    return '⭐ موصى به لك';
  }

  bool _isBreakfast(String name) => name.contains('فطار') || name.contains('فول') || name.contains('بيض') || name.contains('عصير');
  bool _isMainMeal(String name) => name.contains('برجر') || name.contains('شاورما') || name.contains('بيتزا') || name.contains('دجاج') || name.contains('لحم') || name.contains('سمك') || name.contains('وجبة');
  bool _isDessert(String name) => name.contains('كيك') || name.contains('حلو') || name.contains('كنافة') || name.contains('وافل') || name.contains('شوكولا') || name.contains('تشيز');
  bool _isDrink(String name) => name.contains('عصير') || name.contains('قهوة') || name.contains('شاي') || name.contains('ميلك') || name.contains('فرابيه') || name.contains('مشروب');

  // ═══════════════════════════════════════════════════════════════
  //  2. توقع وقت التوصيل (ETA Prediction)
  // ═══════════════════════════════════════════════════════════════

  /// حساب ETA ذكي بناءً على: المسافة + الوقت + حالة المرور + تحضير الوجبة
  ETAPrediction predictETA({
    required LatLng restaurantPos,
    required LatLng customerPos,
    required String restaurantCategory,
    int itemCount = 1,
  }) {
    // 1. حساب المسافة (كم)
    final distanceKm = _distCalc.as(LengthUnit.Kilometer, restaurantPos, customerPos);

    // 2. سرعة السائق المتوقعة (كم/ساعة) حسب حالة المرور
    final hour = DateTime.now().hour;
    final weekday = DateTime.now().weekday;
    double avgSpeedKmh;
    String trafficStatus;

    if ((hour >= 7 && hour <= 9) || (hour >= 16 && hour <= 19)) {
      avgSpeedKmh = 18; // ساعة ذروة
      trafficStatus = '🔴 ازدحام شديد';
    } else if ((hour >= 10 && hour <= 15) || (hour >= 20 && hour <= 22)) {
      avgSpeedKmh = 30; // حركة عادية
      trafficStatus = '🟡 حركة معتدلة';
    } else {
      avgSpeedKmh = 40; // ليلاً - طرق فارغة
      trafficStatus = '🟢 طرق فارغة';
    }

    // عطلة نهاية الأسبوع (الجمعة/السبت) أقل ازدحاماً
    if (weekday == 5 || weekday == 6) avgSpeedKmh *= 1.15;

    // 3. وقت القيادة (دقائق)
    final driveMinutes = (distanceKm / avgSpeedKmh) * 60;

    // 4. وقت تحضير الوجبة
    double prepMinutes;
    if (restaurantCategory.contains('حلويات') || restaurantCategory.contains('مشروبات')) {
      prepMinutes = 5 + itemCount * 2.0;
    } else if (restaurantCategory.contains('سريع') || restaurantCategory.contains('شاورما')) {
      prepMinutes = 8 + itemCount * 3.0;
    } else if (restaurantCategory.contains('بحري') || restaurantCategory.contains('مشويات')) {
      prepMinutes = 15 + itemCount * 4.0;
    } else {
      prepMinutes = 10 + itemCount * 3.0;
    }

    // 5. وقت انتظار السائق + تسليم
    const pickupMinutes = 3.0;
    const deliveryMinutes = 2.0;

    final totalMinutes = prepMinutes + pickupMinutes + driveMinutes + deliveryMinutes;
    final confidence = _calculateConfidence(distanceKm, hour);

    return ETAPrediction(
      totalMinutes: totalMinutes.round(),
      prepMinutes: prepMinutes.round(),
      driveMinutes: driveMinutes.round(),
      distanceKm: distanceKm,
      trafficStatus: trafficStatus,
      confidence: confidence,
      breakdown: {
        'تحضير الوجبة': '${prepMinutes.round()} د',
        'انتظار السائق': '${pickupMinutes.round()} د',
        'القيادة (${distanceKm.toStringAsFixed(1)} كم)': '${driveMinutes.round()} د',
        'التسليم': '${deliveryMinutes.round()} د',
      },
    );
  }

  double _calculateConfidence(double distKm, int hour) {
    double conf = 0.92;
    if (distKm > 10) conf -= 0.08;
    if (hour >= 7 && hour <= 9 || hour >= 16 && hour <= 19) conf -= 0.05;
    return (conf * 100).clamp(70, 98);
  }

  // ═══════════════════════════════════════════════════════════════
  //  3. تحسين مسارات التوصيل (Route Optimization - TSP)
  // ═══════════════════════════════════════════════════════════════

  /// حل مشكلة TSP بخوارزمية Nearest Neighbor
  RouteOptimizationResult optimizeRoute({
    required LatLng driverPos,
    required List<DeliveryStop> stops,
  }) {
    final res = _nearestNeighbor(driverPos, stops);
    return res;
  }

  /// ══════════════════════════════════════════════════════
  ///  مقارنة أربع خوارزميات TSP — للبحث الأكاديمي
  /// ══════════════════════════════════════════════════════
  List<AlgorithmBenchmark> compareAllAlgorithms({
    required LatLng driverPos,
    required List<DeliveryStop> stops,
  }) {
    final results = <AlgorithmBenchmark>[];

    // 1. Nearest Neighbor
    final sw1 = Stopwatch()..start();
    final nn = _nearestNeighbor(driverPos, stops);
    sw1.stop();
    results.add(AlgorithmBenchmark(
      name: 'Nearest Neighbor',
      nameAr: 'أقرب جار',
      distanceKm: nn.totalDistanceKm,
      timeMinutes: nn.totalTimeMinutes,
      execMicros: sw1.elapsedMicroseconds,
      complexity: 'O(n²)',
      description: 'تختار دائماً أقرب نقطة غير مزارة. سريعة لكنها لا تضمن الحل الأمثل.',
      color: 0xFF3949AB,
    ));

    // 2. Greedy (sort by distance from depot)
    final sw2 = Stopwatch()..start();
    final gr = _greedyAlgorithm(driverPos, stops);
    sw2.stop();
    results.add(AlgorithmBenchmark(
      name: 'Greedy',
      nameAr: 'الجشع',
      distanceKm: gr.totalDistanceKm,
      timeMinutes: gr.totalTimeMinutes,
      execMicros: sw2.elapsedMicroseconds,
      complexity: 'O(n log n)',
      description: 'ترتب النقاط تصاعدياً بالمسافة من نقطة البداية. بسيطة وسريعة.',
      color: 0xFF00897B,
    ));

    // 3. 2-Opt (improve Nearest Neighbor by reversing segments)
    final sw3 = Stopwatch()..start();
    final twoOpt = _twoOptAlgorithm(driverPos, stops);
    sw3.stop();
    results.add(AlgorithmBenchmark(
      name: '2-Opt',
      nameAr: 'ثنائي المثلى',
      distanceKm: twoOpt.totalDistanceKm,
      timeMinutes: twoOpt.totalTimeMinutes,
      execMicros: sw3.elapsedMicroseconds,
      complexity: 'O(n²) iterations',
      description: 'تحسّن حل Nearest Neighbor بعكس المقاطع التي تتقاطع. أدق وأبطأ قليلاً.',
      color: 0xFFE65100,
    ));

    // 4. Genetic Algorithm (simplified for mobile)
    final sw4 = Stopwatch()..start();
    final ga = _geneticAlgorithm(driverPos, stops);
    sw4.stop();
    results.add(AlgorithmBenchmark(
      name: 'Genetic Algorithm',
      nameAr: 'الخوارزمية الجينية',
      distanceKm: ga.totalDistanceKm,
      timeMinutes: ga.totalTimeMinutes,
      execMicros: sw4.elapsedMicroseconds,
      complexity: 'O(g×n²)',
      description: 'تحاكي الانتقاء الطبيعي لتطوير الحلول عبر أجيال. الأدق ولكن الأبطأ.',
      color: 0xFF7B1FA2,
    ));

    return results;
  }

  // ─── Algorithm 1: Nearest Neighbor ───────────────────────────
  RouteOptimizationResult _nearestNeighbor(LatLng driverPos, List<DeliveryStop> stops) {
    if (stops.isEmpty) return _emptyResult();
    final remaining = List<DeliveryStop>.from(stops);
    final ordered = <DeliveryStop>[];
    var current = driverPos;
    double dist = 0;
    while (remaining.isNotEmpty) {
      double minD = double.infinity; int minI = 0;
      for (int i = 0; i < remaining.length; i++) {
        final d = _distCalc.as(LengthUnit.Kilometer, current, remaining[i].position);
        if (d < minD) { minD = d; minI = i; }
      }
      dist += minD;
      current = remaining[minI].position;
      ordered.add(remaining.removeAt(minI));
    }
    return _buildResult(ordered, dist, _originalDist(driverPos, stops));
  }

  // ─── Algorithm 2: Greedy (sorted by distance from start) ─────
  RouteOptimizationResult _greedyAlgorithm(LatLng driverPos, List<DeliveryStop> stops) {
    if (stops.isEmpty) return _emptyResult();
    final sorted = List<DeliveryStop>.from(stops)
      ..sort((a, b) => _distCalc.as(LengthUnit.Kilometer, driverPos, a.position)
          .compareTo(_distCalc.as(LengthUnit.Kilometer, driverPos, b.position)));
    double dist = 0;
    LatLng prev = driverPos;
    for (var s in sorted) {
      dist += _distCalc.as(LengthUnit.Kilometer, prev, s.position);
      prev = s.position;
    }
    return _buildResult(sorted, dist, _originalDist(driverPos, stops));
  }

  // ─── Algorithm 3: 2-Opt ──────────────────────────────────────
  RouteOptimizationResult _twoOptAlgorithm(LatLng driverPos, List<DeliveryStop> stops) {
    if (stops.isEmpty) return _emptyResult();
    // Start with Nearest Neighbor solution
    var route = _nearestNeighbor(driverPos, stops).orderedStops;
    bool improved = true;
    while (improved) {
      improved = false;
      for (int i = 0; i < route.length - 1; i++) {
        for (int j = i + 2; j < route.length; j++) {
          // Current edges: (prev→i) + (j→next), reversed: (prev→j) + (i→next)
          final a = i == 0 ? driverPos : route[i - 1].position;
          final b = route[i].position;
          final c = route[j].position;
          final d = j + 1 < route.length ? route[j + 1].position : route[j].position;
          final currentDist = _distCalc.as(LengthUnit.Kilometer, a, b) +
              _distCalc.as(LengthUnit.Kilometer, c, d);
          final newDist = _distCalc.as(LengthUnit.Kilometer, a, c) +
              _distCalc.as(LengthUnit.Kilometer, b, d);
          if (newDist < currentDist - 0.001) {
            route = [...route.sublist(0, i), ...route.sublist(i, j + 1).reversed, ...route.sublist(j + 1)];
            improved = true;
          }
        }
      }
    }
    double dist = _distCalc.as(LengthUnit.Kilometer, driverPos, route.first.position);
    for (int i = 1; i < route.length; i++) {
      dist += _distCalc.as(LengthUnit.Kilometer, route[i - 1].position, route[i].position);
    }
    return _buildResult(route, dist, _originalDist(driverPos, stops));
  }

  // ─── Algorithm 4: Genetic Algorithm (simplified) ─────────────
  RouteOptimizationResult _geneticAlgorithm(LatLng driverPos, List<DeliveryStop> stops) {
    if (stops.isEmpty) return _emptyResult();
    final rng = Random(42);
    const popSize = 40;
    const generations = 60;

    // Generate initial population
    var population = List.generate(popSize, (_) {
      final individual = List<DeliveryStop>.from(stops)..shuffle(rng);
      return individual;
    });

    List<DeliveryStop> best = population.first;
    double bestDist = _routeDist(driverPos, best);

    for (int gen = 0; gen < generations; gen++) {
      // Evaluate fitness
      population.sort((a, b) => _routeDist(driverPos, a).compareTo(_routeDist(driverPos, b)));
      if (_routeDist(driverPos, population.first) < bestDist) {
        best = population.first;
        bestDist = _routeDist(driverPos, best);
      }
      // Create next generation: keep top 50%, crossover + mutate rest
      final nextGen = <List<DeliveryStop>>[...population.take(popSize ~/ 2)];
      while (nextGen.length < popSize) {
        final p1 = population[rng.nextInt(popSize ~/ 2)];
        final p2 = population[rng.nextInt(popSize ~/ 2)];
        // Order crossover (OX)
        final child = _oxCrossover(p1, p2, rng);
        // Mutation: swap 2 random elements
        if (rng.nextDouble() < 0.3 && child.length >= 2) {
          final i1 = rng.nextInt(child.length);
          final i2 = rng.nextInt(child.length);
          final tmp = child[i1]; child[i1] = child[i2]; child[i2] = tmp;
        }
        nextGen.add(child);
      }
      population = nextGen;
    }
    return _buildResult(best, bestDist, _originalDist(driverPos, stops));
  }

  List<DeliveryStop> _oxCrossover(List<DeliveryStop> p1, List<DeliveryStop> p2, Random rng) {
    final n = p1.length;
    if (n <= 1) return List.from(p1);
    final a = rng.nextInt(n);
    final b = rng.nextInt(n);
    final start = a < b ? a : b;
    final end = a < b ? b : a;
    final segment = p1.sublist(start, end + 1);
    final rest = p2.where((s) => !segment.any((e) => e.orderId == s.orderId)).toList();
    return [...rest.take(start), ...segment, ...rest.skip(start)];
  }

  double _routeDist(LatLng start, List<DeliveryStop> route) {
    if (route.isEmpty) return 0;
    double d = _distCalc.as(LengthUnit.Kilometer, start, route.first.position);
    for (int i = 1; i < route.length; i++) {
      d += _distCalc.as(LengthUnit.Kilometer, route[i - 1].position, route[i].position);
    }
    return d;
  }

  double _originalDist(LatLng start, List<DeliveryStop> stops) {
    if (stops.isEmpty) return 0;
    double d = 0; LatLng prev = start;
    for (var s in stops) { d += _distCalc.as(LengthUnit.Kilometer, prev, s.position); prev = s.position; }
    return d;
  }

  RouteOptimizationResult _buildResult(List<DeliveryStop> ordered, double dist, double originalDist) {
    const avgSpeed = 25.0;
    final saved = (originalDist - dist).clamp(0, double.infinity);
    return RouteOptimizationResult(
      orderedStops: ordered,
      totalDistanceKm: dist,
      totalTimeMinutes: (dist / avgSpeed * 60).round(),
      savedDistanceKm: saved.toDouble(),
      savedTimeMinutes: (saved / avgSpeed * 60).round(),
    );
  }

  RouteOptimizationResult _emptyResult() =>
      RouteOptimizationResult(orderedStops: [], totalDistanceKm: 0, totalTimeMinutes: 0, savedDistanceKm: 0, savedTimeMinutes: 0);

  // ═══════════════════════════════════════════════════════════════
  //  4. بوت المحادثة الذكي (AI Chatbot)
  // ═══════════════════════════════════════════════════════════════

  /// معالجة رسالة المستخدم وإرجاع رد ذكي
  Future<ChatbotResponse> processMessage(String message, String userId) async {
    final lower = message.trim().toLowerCase();
    // Order status queries
    if (_matchesAny(lower, ['أين طلبي', 'وين طلبي', 'حالة الطلب', 'تتبع', 'track', 'order status', 'وصل طلبي'])) {
      final orders = await _db.getUserOrders(userId);
      if (orders.isEmpty) {
        return ChatbotResponse(text: 'لا توجد لديك طلبات حالياً. يمكنك تصفح المطاعم وإنشاء طلب جديد! 🛒', type: ResponseType.info, canEscalate: false);
      }
      final latest = orders.first;
      final statusAr = _statusToArabic(latest.status);
      return ChatbotResponse(
        text: '📦 آخر طلب لك (#${latest.id.length > 8 ? latest.id.substring(0, 8) : latest.id}):\n\n'
            '• الحالة: $statusAr\n'
            '• المبلغ: ${latest.totalAmount.toStringAsFixed(0)} ج.س\n\n'
            '${_getStatusTip(latest.status)}',
        type: ResponseType.orderStatus, canEscalate: false, orderId: latest.id,
      );
    }
    // Cancel order
    if (_matchesAny(lower, ['إلغاء', 'الغي', 'الغاء', 'cancel', 'ارجع طلبي'])) {
      return ChatbotResponse(
        text: '⚠️ لإلغاء الطلب:\n\n'
            '1. إذا كان الطلب "قيد الانتظار" يمكن إلغاؤه مباشرة\n'
            '2. إذا بدأ التحضير، سيتم خصم رسوم 20%\n'
            '3. إذا كان في الطريق، لا يمكن الإلغاء\n\n'
            'هل تريد تصعيد الموضوع للإدارة؟',
        type: ResponseType.action, canEscalate: true,
      );
    }
    // Delivery time
    if (_matchesAny(lower, ['كم يوصل', 'متى يوصل', 'وقت التوصيل', 'كم المدة', 'delivery time', 'eta'])) {
      return ChatbotResponse(
        text: '⏱️ وقت التوصيل يعتمد على:\n\n'
            '• المسافة بين المطعم وموقعك\n'
            '• حالة المرور الحالية\n'
            '• وقت تحضير الوجبة\n\n'
            'المتوسط: 20-40 دقيقة\n'
            'يمكنك تتبع طلبك مباشرة من صفحة الطلبات! 📍',
        type: ResponseType.info, canEscalate: false,
      );
    }
    // Payment
    if (_matchesAny(lower, ['الدفع', 'طريقة الدفع', 'payment', 'فلوس', 'محفظة', 'wallet'])) {
      return ChatbotResponse(
        text: '💳 طرق الدفع المتاحة:\n\n'
            '1. 💵 الدفع عند الاستلام (كاش)\n'
            '2. 📱 المحفظة الإلكترونية\n'
            '3. 🎫 كوبونات الخصم\n\n'
            'رصيد محفظتك يمكنك شحنه من صفحة "حسابي" ← "المحفظة"',
        type: ResponseType.info, canEscalate: false,
      );
    }
    // Complaint
    if (_matchesAny(lower, ['شكوى', 'مشكلة', 'complaint', 'problem', 'خراب', 'سيء', 'بارد'])) {
      return ChatbotResponse(
        text: '😔 نأسف لسماع ذلك!\n\n'
            'سيتم تصعيد شكواك للإدارة فوراً.\n'
            'سيتواصل معك فريق الدعم خلال 15 دقيقة.\n\n'
            'رقم المرجع: #SUP${DateTime.now().millisecondsSinceEpoch % 10000}',
        type: ResponseType.escalated, canEscalate: false,
      );
    }
    // Greetings
    if (_matchesAny(lower, ['مرحبا', 'هلا', 'السلام', 'hello', 'hi', 'اهلا', 'صباح', 'مساء'])) {
      final hour = DateTime.now().hour;
      final greeting = hour < 12 ? 'صباح الخير ☀️' : hour < 17 ? 'مرحباً 👋' : 'مساء الخير 🌙';
      return ChatbotResponse(
        text: '$greeting\n\nأنا المساعد الذكي لتطبيق محمود! 🤖\n\nيمكنني مساعدتك في:\n'
            '• 📦 تتبع طلبك\n• ❌ إلغاء الطلب\n• ⏱️ وقت التوصيل\n• 💳 طرق الدفع\n• 📝 تقديم شكوى\n\nكيف أقدر أساعدك؟',
        type: ResponseType.greeting, canEscalate: false,
      );
    }
    // Default - didn't understand
    return ChatbotResponse(
      text: '🤔 لم أفهم طلبك بالضبط.\n\nجرّب أحد هذه الأوامر:\n'
          '• "أين طلبي"\n• "إلغاء الطلب"\n• "وقت التوصيل"\n• "طرق الدفع"\n• "عندي مشكلة"\n\n'
          'أو اكتب "مساعدة" لعرض كل الخيارات.',
      type: ResponseType.fallback, canEscalate: true,
    );
  }

  bool _matchesAny(String input, List<String> keywords) => keywords.any((k) => input.contains(k));

  String _statusToArabic(String status) {
    switch (status) {
      case 'pending': return '⏳ قيد الانتظار';
      case 'preparing': return '👨‍🍳 جاري التحضير';
      case 'out_for_delivery': return '🛵 في الطريق إليك';
      case 'delivered': return '✅ تم التوصيل';
      default: return status;
    }
  }

  String _getStatusTip(String status) {
    switch (status) {
      case 'pending': return '💡 طلبك قيد المراجعة من المطعم. ستتلقى إشعاراً عند بدء التحضير.';
      case 'preparing': return '💡 المطعم يحضر طلبك الآن! سيكون جاهزاً قريباً.';
      case 'out_for_delivery': return '💡 السائق في طريقه إليك! يمكنك تتبعه على الخريطة.';
      case 'delivered': return '💡 طلبك وصل! نتمنى أن ينال إعجابك 😊';
      default: return '';
    }
  }
}

// ═══ Data Classes ═══════════════════════════════════════════════

class _ScoredItem {
  final Product product;
  final double score;
  _ScoredItem({required this.product, required this.score});
}

class ETAPrediction {
  final int totalMinutes;
  final int prepMinutes;
  final int driveMinutes;
  final double distanceKm;
  final String trafficStatus;
  final double confidence;
  final Map<String, String> breakdown;
  ETAPrediction({required this.totalMinutes, required this.prepMinutes, required this.driveMinutes, required this.distanceKm, required this.trafficStatus, required this.confidence, required this.breakdown});
}

class DeliveryStop {
  final String orderId;
  final String customerName;
  final LatLng position;
  DeliveryStop({required this.orderId, required this.customerName, required this.position});
}

class RouteOptimizationResult {
  final List<DeliveryStop> orderedStops;
  final double totalDistanceKm;
  final int totalTimeMinutes;
  final double savedDistanceKm;
  final int savedTimeMinutes;
  RouteOptimizationResult({required this.orderedStops, required this.totalDistanceKm, required this.totalTimeMinutes, required this.savedDistanceKm, required this.savedTimeMinutes});
}

enum ResponseType { greeting, orderStatus, action, info, escalated, fallback }

class ChatbotResponse {
  final String text;
  final ResponseType type;
  final bool canEscalate;
  final String? orderId;
  ChatbotResponse({required this.text, required this.type, required this.canEscalate, this.orderId});
}

/// نتائج مقارنة الخوارزميات — للبحث الأكاديمي
class AlgorithmBenchmark {
  final String name;
  final String nameAr;
  final double distanceKm;
  final int timeMinutes;
  final int execMicros;
  final String complexity;
  final String description;
  final int color; // ARGB int for Color()

  AlgorithmBenchmark({
    required this.name,
    required this.nameAr,
    required this.distanceKm,
    required this.timeMinutes,
    required this.execMicros,
    required this.complexity,
    required this.description,
    required this.color,
  });

  /// توفير المسافة مقارنةً بالأسوأ
  double savingsPercent(double worstDist) =>
      worstDist > 0 ? ((worstDist - distanceKm) / worstDist * 100) : 0;
}
