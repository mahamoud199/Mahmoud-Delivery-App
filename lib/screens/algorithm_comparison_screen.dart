import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:mahmoud_delivery/services/ai_service.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';

class AlgorithmComparisonScreen extends StatefulWidget {
  const AlgorithmComparisonScreen({super.key});
  @override
  State<AlgorithmComparisonScreen> createState() => _AlgorithmComparisonScreenState();
}

class _AlgorithmComparisonScreenState extends State<AlgorithmComparisonScreen>
    with SingleTickerProviderStateMixin {
  final AIService _ai = AIService();
  late TabController _tabs;
  List<AlgorithmBenchmark>? _results;
  bool _isRunning = false;
  int _selectedN = 5;

  final LatLng _driver = const LatLng(15.5527, 32.5324);

  List<DeliveryStop> get _stops => _selectedN == 5 ? [
    DeliveryStop(orderId: 'ORD-1', customerName: 'أحمد — بحري', position: const LatLng(15.6011, 32.5346)),
    DeliveryStop(orderId: 'ORD-2', customerName: 'فاطمة — أم درمان', position: const LatLng(15.6490, 32.4827)),
    DeliveryStop(orderId: 'ORD-3', customerName: 'خالد — الرياض', position: const LatLng(15.5650, 32.5800)),
    DeliveryStop(orderId: 'ORD-4', customerName: 'سارة — الخرطوم 2', position: const LatLng(15.5200, 32.5100)),
    DeliveryStop(orderId: 'ORD-5', customerName: 'محمود — المقرن', position: const LatLng(15.5430, 32.5550)),
  ] : [
    DeliveryStop(orderId: 'ORD-1', customerName: 'أحمد', position: const LatLng(15.6011, 32.5346)),
    DeliveryStop(orderId: 'ORD-2', customerName: 'فاطمة', position: const LatLng(15.6490, 32.4827)),
    DeliveryStop(orderId: 'ORD-3', customerName: 'خالد', position: const LatLng(15.5650, 32.5800)),
    DeliveryStop(orderId: 'ORD-4', customerName: 'سارة', position: const LatLng(15.5200, 32.5100)),
    DeliveryStop(orderId: 'ORD-5', customerName: 'محمود', position: const LatLng(15.5430, 32.5550)),
    DeliveryStop(orderId: 'ORD-6', customerName: 'نور', position: const LatLng(15.5880, 32.4980)),
    DeliveryStop(orderId: 'ORD-7', customerName: 'عمر', position: const LatLng(15.5100, 32.5600)),
    DeliveryStop(orderId: 'ORD-8', customerName: 'هالة', position: const LatLng(15.5700, 32.5200)),
    DeliveryStop(orderId: 'ORD-9', customerName: 'يوسف', position: const LatLng(15.6200, 32.5500)),
    DeliveryStop(orderId: 'ORD-10', customerName: 'ليلى', position: const LatLng(15.5350, 32.4900)),
  ];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _runComparison();
  }

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  Future<void> _runComparison() async {
    setState(() { _isRunning = true; _results = null; });
    await Future.delayed(const Duration(milliseconds: 80));
    final res = await Future.microtask(() => _ai.compareAllAlgorithms(driverPos: _driver, stops: _stops));
    if (mounted) setState(() { _results = res; _isRunning = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).cardColor,
        elevation: 0,
        title: Row(children: [
          Container(padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.science_rounded, color: Colors.white, size: 20)),
          const SizedBox(width: 10),
          const Text('مقارنة خوارزميات TSP', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        ]),
        bottom: TabBar(controller: _tabs, indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor, unselectedLabelColor: AppTheme.subTextColor,
          tabs: const [Tab(text: '📊 النتائج'), Tab(text: '📖 الشرح')]),
        actions: [
          PopupMenuButton<int>(
            icon: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
              child: Text('n=$_selectedN', style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 12))),
            onSelected: (v) { _selectedN = v; _runComparison(); },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 5, child: Text('5 نقاط')),
              const PopupMenuItem(value: 10, child: Text('10 نقاط')),
            ],
          ),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _runComparison),
        ],
      ),
      body: _isRunning ? _loading() : TabBarView(controller: _tabs, children: [_resultsTab(), _explanationTab()]),
    );
  }

  Widget _loading() => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    const CircularProgressIndicator(color: AppTheme.primaryColor),
    const SizedBox(height: 14),
    Text('تشغيل الخوارزميات الأربع على $_selectedN نقاط...', style: const TextStyle(color: AppTheme.subTextColor)),
  ]));

  Widget _resultsTab() {
    final r = _results; if (r == null) return _loading();
    final best = r.reduce((a, b) => a.distanceKm < b.distanceKm ? a : b);
    final maxDist = r.map((x) => x.distanceKm).reduce((a, b) => a > b ? a : b);
    final maxTime = r.map((x) => x.execMicros).reduce((a, b) => a > b ? a : b);
    return ListView(padding: const EdgeInsets.all(16), physics: const BouncingScrollPhysics(), children: [
      // Best badge
      Container(padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [Color(best.color), Color(best.color).withValues(alpha: 0.7)]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Color(best.color).withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 6))]),
        child: Row(children: [
          const Text('🏆', style: TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('الأفضل: ${best.nameAr}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            Text('${best.distanceKm.toStringAsFixed(2)} كم • ${best.timeMinutes} دقيقة',
                style: const TextStyle(color: Colors.white70, fontSize: 11)),
            Text('توفير ${best.savingsPercent(maxDist).toStringAsFixed(1)}% من المسافة',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
          ])),
        ])),
      const SizedBox(height: 20),
      _header('📏 مقارنة المسافة الكلية'),
      const SizedBox(height: 10),
      ...r.map((alg) => _barRow(alg, maxDist, alg.name == best.name)),
      const SizedBox(height: 20),
      _header('⚡ زمن التنفيذ (ميكروثانية)'),
      const SizedBox(height: 10),
      Container(decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor)),
        child: Column(children: r.map((alg) {
          final ratio = maxTime > 0 ? alg.execMicros / maxTime : 1.0;
          final c = Color(alg.color);
          return Padding(padding: const EdgeInsets.fromLTRB(14, 10, 14, 10), child: Row(children: [
            SizedBox(width: 90, child: Text(alg.nameAr, style: const TextStyle(fontSize: 11))),
            Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: ratio, minHeight: 8,
                backgroundColor: c.withValues(alpha: 0.1), valueColor: AlwaysStoppedAnimation(c)))),
            const SizedBox(width: 8),
            Text('${alg.execMicros} μs', style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.bold)),
          ]));
        }).toList())),
      const SizedBox(height: 20),
      _header('📋 جدول المقارنة'),
      const SizedBox(height: 10),
      _table(r, best.name),
      const SizedBox(height: 16),
      Container(padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [Icon(Icons.lightbulb_outline_rounded, size: 15, color: AppTheme.primaryColor), SizedBox(width: 6),
            Text('استنتاج بحثي', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 12))]),
          const SizedBox(height: 8),
          Text('عند n=$_selectedN: الخوارزمية الجينية تحقق أقل مسافة، بينما 2-Opt هي التوازن الأمثل (جودة/سرعة). Nearest Neighbor مناسبة للطلبات الفورية.',
            style: TextStyle(color: Colors.grey[500], fontSize: 11, height: 1.5)),
        ])),
      const SizedBox(height: 20),
    ]);
  }

  Widget _barRow(AlgorithmBenchmark alg, double maxDist, bool isBest) {
    final c = Color(alg.color);
    return Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isBest ? c.withValues(alpha: 0.5) : Theme.of(context).dividerColor, width: isBest ? 2 : 1)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (isBest) const Text('🏆 ', style: TextStyle(fontSize: 13)),
          Text(alg.nameAr, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 13)),
          const Spacer(),
          Text('${alg.distanceKm.toStringAsFixed(2)} كم', style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 13)),
        ]),
        const SizedBox(height: 8),
        ClipRRect(borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: maxDist > 0 ? alg.distanceKm / maxDist : 1.0, minHeight: 10,
            backgroundColor: c.withValues(alpha: 0.1), valueColor: AlwaysStoppedAnimation(c))),
        const SizedBox(height: 4),
        Text(alg.complexity, style: TextStyle(color: Colors.grey[500], fontSize: 10)),
      ]));
  }

  Widget _table(List<AlgorithmBenchmark> r, String bestName) {
    return Container(decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Theme.of(context).dividerColor)),
      child: Table(
        columnWidths: const {0: FlexColumnWidth(2.2), 1: FlexColumnWidth(1.4), 2: FlexColumnWidth(1), 3: FlexColumnWidth(1.6)},
        children: [
          TableRow(decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.1),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12))),
            children: [_th('الخوارزمية'), _th('المسافة'), _th('الوقت'), _th('التعقيد')]),
          ...r.map((alg) => TableRow(
            decoration: alg.name == bestName ? BoxDecoration(color: Color(alg.color).withValues(alpha: 0.05)) : null,
            children: [
              _td('${alg.nameAr}${alg.name == bestName ? ' 🏆' : ''}', bold: alg.name == bestName),
              _td('${alg.distanceKm.toStringAsFixed(2)} كم'),
              _td('${alg.timeMinutes} د'),
              _td(alg.complexity),
            ])),
        ]));
  }

  Widget _th(String t) => Padding(padding: const EdgeInsets.all(9),
    child: Text(t, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 10)));
  Widget _td(String t, {bool bold = false}) => Padding(padding: const EdgeInsets.all(8),
    child: Text(t, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: bold ? FontWeight.bold : FontWeight.normal)));
  Widget _header(String t) => Row(children: [
    Container(width: 4, height: 18, decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(2))),
    const SizedBox(width: 10),
    Text(t, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 14, fontWeight: FontWeight.bold)),
  ]);

  Widget _explanationTab() {
    final algData = [
      ('1️⃣ Nearest Neighbor — أقرب جار', const Color(0xFF3949AB), 'O(n²)',
       'ابدأ من موقع السائق، انتقل دائماً لأقرب نقطة غير مزارة.\n\n✅ بسيطة وسريعة جداً.\n❌ لا تضمن الحل الأمثل.\n📌 مثالية للطلبات الفورية.'),
      ('2️⃣ Greedy — الجشع', const Color(0xFF00897B), 'O(n log n)',
       'رتّب النقاط تصاعدياً بمسافتها من نقطة البداية ثم نفّذها.\n\n✅ الأسرع من حيث التعقيد.\n❌ لا تأخذ المسافة بين النقاط.\n📌 مناسبة للمناطق القريبة.'),
      ('3️⃣ 2-Opt — ثنائي المثلى', const Color(0xFFE65100), 'O(n²) تكرار',
       'حسّن حل NN بعكس المقاطع المتقاطعة حتى التقارب.\n\n✅ التوازن المثالي جودة/سرعة.\n❌ قد تقع في محيط محلي.\n📌 الأنسب للإنتاج الفعلي.'),
      ('4️⃣ Genetic — الجينية', const Color(0xFF7B1FA2), 'O(g×n²)',
       'تحاكي الانتقاء الطبيعي — تولّد مجتمعاً من الحلول وتطوّرها عبر أجيال.\n\n✅ الأقدر على تجنب المحيط المحلي.\n❌ الأبطأ — 60 جيل × n² عملية.\n📌 مثالية لجدولة التوصيل الليلي.'),
    ];
    return ListView(padding: const EdgeInsets.all(16), physics: const BouncingScrollPhysics(), children: [
      _header('📚 شرح الخوارزميات الأربع'),
      const SizedBox(height: 14),
      ...algData.map((d) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: d.$2.withValues(alpha: 0.3)),
          boxShadow: [BoxShadow(color: d.$2.withValues(alpha: 0.07), blurRadius: 8, offset: const Offset(0, 4))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: d.$2.withValues(alpha: 0.1), borderRadius: const BorderRadius.vertical(top: Radius.circular(16))),
            child: Row(children: [
              Expanded(child: Text(d.$1, style: TextStyle(color: d.$2, fontWeight: FontWeight.bold, fontSize: 13))),
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: d.$2.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                child: Text(d.$3, style: TextStyle(color: d.$2, fontSize: 9, fontWeight: FontWeight.bold))),
            ])),
          Padding(padding: const EdgeInsets.all(16),
            child: Text(d.$4, style: TextStyle(color: Colors.grey[500], fontSize: 12, height: 1.6))),
        ]),
      )),
    ]);
  }
}
