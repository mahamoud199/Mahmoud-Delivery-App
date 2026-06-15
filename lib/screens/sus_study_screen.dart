import 'package:flutter/material.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';

/// شاشة دراسة قابلية الاستخدام (System Usability Scale - SUS)
/// معيار عالمي يتكوّن من 10 أسئلة — الدرجة من 100
class SusStudyScreen extends StatefulWidget {
  const SusStudyScreen({super.key});
  @override
  State<SusStudyScreen> createState() => _SusStudyScreenState();
}

class _SusStudyScreenState extends State<SusStudyScreen> {
  final _db = DatabaseHelper();
  final Map<int, int> _answers = {}; // question index → score 1-5
  bool _submitted = false;
  double _susScore = 0;
  List<Map<String, dynamic>> _previousResults = [];

  /// أسئلة SUS الرسمية الـ 10 مترجمة للعربية
  static const List<Map<String, dynamic>> _questions = [
    {'q': 'أعتقد أنني سأستخدم هذا التطبيق بشكل متكرر.', 'positive': true},
    {'q': 'وجدت التطبيق معقداً بشكل غير ضروري.', 'positive': false},
    {'q': 'شعرت أن التطبيق سهل الاستخدام.', 'positive': true},
    {'q': 'أعتقد أنني سأحتاج إلى دعم تقني لاستخدام هذا التطبيق.', 'positive': false},
    {'q': 'وجدت أن وظائف التطبيق متكاملة ومتسقة.', 'positive': true},
    {'q': 'شعرت أن هناك تناقضاً كبيراً في التطبيق.', 'positive': false},
    {'q': 'أعتقد أن معظم الناس سيتعلمون استخدام هذا التطبيق بسرعة.', 'positive': true},
    {'q': 'وجدت التطبيق مرهقاً جداً عند الاستخدام.', 'positive': false},
    {'q': 'شعرت بالثقة عند استخدام التطبيق.', 'positive': true},
    {'q': 'كنت بحاجة لتعلّم كثير من الأشياء قبل أن أبدأ في استخدام التطبيق.', 'positive': false},
  ];

  @override
  void initState() {
    super.initState();
    _loadPreviousResults();
  }

  Future<void> _loadPreviousResults() async {
    try {
      final db = await _db.database;
      // Create table if not exists
      await db.execute('''
        CREATE TABLE IF NOT EXISTS sus_results (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          score REAL,
          grade TEXT,
          created_at TEXT,
          answers TEXT
        )
      ''');
      final rows = await db.query('sus_results', orderBy: 'created_at DESC', limit: 10);
      if (mounted) setState(() => _previousResults = rows);
    } catch (_) {}
  }

  double _calculateSUS() {
    double total = 0;
    for (int i = 0; i < _questions.length; i++) {
      final score = _answers[i] ?? 3;
      final positive = _questions[i]['positive'] as bool;
      total += positive ? (score - 1) : (5 - score);
    }
    return total * 2.5; // scale to 100
  }

  String _grade(double score) {
    if (score >= 90) return 'A+ ممتاز';
    if (score >= 80) return 'A جيد جداً';
    if (score >= 70) return 'B جيد';
    if (score >= 60) return 'C مقبول';
    if (score >= 51) return 'D ضعيف';
    return 'F فاشل';
  }

  Color _gradeColor(double score) {
    if (score >= 80) return AppTheme.successColor;
    if (score >= 60) return AppTheme.warningColor;
    return AppTheme.dangerColor;
  }

  String _adjective(double score) {
    if (score >= 85) return 'رائع';
    if (score >= 72) return 'جيد';
    if (score >= 52) return 'مقبول';
    return 'يحتاج تحسين';
  }

  Future<void> _submit() async {
    if (_answers.length < _questions.length) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('يرجى الإجابة على جميع الأسئلة العشرة'),
        backgroundColor: AppTheme.dangerColor, behavior: SnackBarBehavior.floating));
      return;
    }
    final score = _calculateSUS();
    try {
      final db = await _db.database;
      await db.insert('sus_results', {
        'score': score,
        'grade': _grade(score),
        'created_at': DateTime.now().toIso8601String(),
        'answers': _answers.values.join(','),
      });
    } catch (_) {}
    if (mounted) setState(() { _susScore = score; _submitted = true; });
    await _loadPreviousResults();
  }

  void _reset() => setState(() { _answers.clear(); _submitted = false; _susScore = 0; });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).cardColor, elevation: 0,
        title: Row(children: [
          Container(padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.people_alt_rounded, color: Colors.white, size: 20)),
          const SizedBox(width: 10),
          const Text('دراسة قابلية الاستخدام SUS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ]),
        actions: [
          if (_submitted) IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _reset),
        ],
      ),
      body: _submitted ? _resultView() : _surveyView(),
    );
  }

  // ── صفحة الاستبيان ──────────────────────────────────────────
  Widget _surveyView() {
    final progress = _answers.length / _questions.length;
    return Column(children: [
      // Header
      Container(padding: const EdgeInsets.all(16), color: Theme.of(context).cardColor,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('System Usability Scale (SUS)', style: TextStyle(color: AppTheme.primaryColor, fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('معيار عالمي لقياس قابلية الاستخدام — ${_answers.length}/10 إجابات',
              style: const TextStyle(color: AppTheme.subTextColor, fontSize: 11)),
          const SizedBox(height: 10),
          ClipRRect(borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: progress, minHeight: 6,
              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
              valueColor: const AlwaysStoppedAnimation(AppTheme.primaryColor))),
          const SizedBox(height: 8),
          const Row(children: [
            Text('1 = لا أوافق تماماً', style: TextStyle(color: AppTheme.subTextColor, fontSize: 10)),
            Spacer(),
            Text('5 = أوافق تماماً', style: TextStyle(color: AppTheme.subTextColor, fontSize: 10)),
          ]),
        ])),
      Expanded(child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        physics: const BouncingScrollPhysics(),
        itemCount: _questions.length,
        itemBuilder: (ctx, i) => _questionCard(i),
      )),
      // Submit button
      Container(padding: const EdgeInsets.all(16), color: Theme.of(context).cardColor,
        child: SizedBox(width: double.infinity, height: 48,
          child: ElevatedButton(
            onPressed: _answers.length == _questions.length ? _submit : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              disabledBackgroundColor: Colors.grey.withValues(alpha: 0.3),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            child: Text(
              _answers.length == _questions.length ? 'احسب درجة SUS' : 'أجب على ${_questions.length - _answers.length} أسئلة متبقية',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          ))),
    ]);
  }

  Widget _questionCard(int i) {
    final q = _questions[i];
    final answered = _answers.containsKey(i);
    return Container(margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: answered ? AppTheme.primaryColor.withValues(alpha: 0.4) : Theme.of(context).dividerColor),
        boxShadow: answered ? [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.08), blurRadius: 8)] : null),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 24, height: 24, decoration: BoxDecoration(
            color: answered ? AppTheme.primaryColor : Theme.of(context).dividerColor, shape: BoxShape.circle),
            child: Center(child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)))),
          const SizedBox(width: 10),
          Expanded(child: Text(q['q'] as String, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 13, fontWeight: FontWeight.w500))),
          if (answered) const Icon(Icons.check_circle_rounded, color: AppTheme.primaryColor, size: 18),
        ]),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: List.generate(5, (v) {
          final val = v + 1;
          final selected = _answers[i] == val;
          return GestureDetector(
            onTap: () => setState(() => _answers[i] = val),
            child: AnimatedContainer(duration: const Duration(milliseconds: 180),
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: selected ? AppTheme.primaryColor : AppTheme.primaryColor.withValues(alpha: 0.07),
                shape: BoxShape.circle,
                boxShadow: selected ? [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.3), blurRadius: 8)] : null),
              child: Center(child: Text('$val', style: TextStyle(
                color: selected ? Colors.white : AppTheme.primaryColor,
                fontWeight: FontWeight.bold, fontSize: 15)))),
          );
        })),
        const SizedBox(height: 4),
        Row(children: [
          Text('لا أوافق', style: TextStyle(color: Colors.grey[400], fontSize: 9)),
          const Spacer(),
          Text('أوافق تماماً', style: TextStyle(color: Colors.grey[400], fontSize: 9)),
        ]),
      ]));
  }

  // ── صفحة النتيجة ──────────────────────────────────────────
  Widget _resultView() {
    final color = _gradeColor(_susScore);
    final avgScore = _previousResults.isNotEmpty
        ? _previousResults.map((r) => (r['score'] as num).toDouble()).reduce((a, b) => a + b) / _previousResults.length
        : _susScore;
    return ListView(padding: const EdgeInsets.all(20), physics: const BouncingScrollPhysics(), children: [
      // Score circle
      Center(child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: _susScore / 100),
        duration: const Duration(milliseconds: 1200),
        builder: (_, v, __) => SizedBox(width: 180, height: 180, child: Stack(alignment: Alignment.center, children: [
          CircularProgressIndicator(value: v, strokeWidth: 14, backgroundColor: color.withValues(alpha: 0.1),
            valueColor: AlwaysStoppedAnimation(color)),
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_susScore.toStringAsFixed(1), style: TextStyle(color: color, fontSize: 42, fontWeight: FontWeight.bold)),
            Text(_adjective(_susScore), style: TextStyle(color: color, fontSize: 13)),
          ]),
        ])),
      )),
      const SizedBox(height: 16),
      Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Text(_grade(_susScore), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)))),
      const SizedBox(height: 24),
      // Score interpretation
      _sectionHeader('📊 تفسير الدرجة'),
      const SizedBox(height: 10),
      _interpretationTable(),
      const SizedBox(height: 20),
      // Stats
      _sectionHeader('📈 إحصائيات تراكمية (${_previousResults.length} مشارك)'),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: _statCard('درجتك', _susScore.toStringAsFixed(1), color)),
        const SizedBox(width: 10),
        Expanded(child: _statCard('المتوسط', avgScore.toStringAsFixed(1), AppTheme.primaryColor)),
        const SizedBox(width: 10),
        Expanded(child: _statCard('المشاركون', '${_previousResults.length}', AppTheme.accentColor)),
      ]),
      const SizedBox(height: 20),
      // Previous results
      if (_previousResults.length > 1) ...[
        _sectionHeader('📋 نتائج المشاركين السابقين'),
        const SizedBox(height: 10),
        ..._previousResults.take(5).map((r) {
          final s = (r['score'] as num).toDouble();
          final c = _gradeColor(s);
          return Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Theme.of(context).dividerColor)),
            child: Row(children: [
              CircleAvatar(radius: 16, backgroundColor: c.withValues(alpha: 0.15),
                child: Text(s.toStringAsFixed(0), style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.bold))),
              const SizedBox(width: 12),
              Expanded(child: Text(r['grade'] as String? ?? '', style: const TextStyle(fontSize: 12))),
              Text(r['created_at'] as String? ?? '', style: const TextStyle(color: AppTheme.subTextColor, fontSize: 9)),
            ]));
        }),
      ],
      const SizedBox(height: 20),
      ElevatedButton.icon(
        onPressed: _reset,
        icon: const Icon(Icons.refresh_rounded, color: Colors.white),
        label: const Text('إجراء استبيان جديد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
    ]);
  }

  Widget _interpretationTable() {
    final grades = [
      ('≥ 90', 'A+', 'ممتاز — أفضل 10%', AppTheme.successColor),
      ('80-89', 'A', 'جيد جداً — أفضل 25%', const Color(0xFF43A047)),
      ('70-79', 'B', 'جيد — أعلى المتوسط', AppTheme.warningColor),
      ('60-69', 'C', 'مقبول — المتوسط', Colors.orange),
      ('51-59', 'D', 'ضعيف — أقل المتوسط', Colors.deepOrange),
      ('< 51', 'F', 'فاشل — يجب التحسين', AppTheme.dangerColor),
    ];
    return Container(decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Theme.of(context).dividerColor)),
      child: Column(children: grades.map((g) {
        final isCurrent = (_susScore >= 90 && g.$1 == '≥ 90') ||
            (_susScore >= 80 && _susScore < 90 && g.$1 == '80-89') ||
            (_susScore >= 70 && _susScore < 80 && g.$1 == '70-79') ||
            (_susScore >= 60 && _susScore < 70 && g.$1 == '60-69') ||
            (_susScore >= 51 && _susScore < 60 && g.$1 == '51-59') ||
            (_susScore < 51 && g.$1 == '< 51');
        return Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          color: isCurrent ? g.$4.withValues(alpha: 0.08) : null,
          child: Row(children: [
            Container(width: 40, padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              decoration: BoxDecoration(color: g.$4.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
              child: Center(child: Text(g.$2, style: TextStyle(color: g.$4, fontWeight: FontWeight.bold, fontSize: 11)))),
            const SizedBox(width: 10),
            SizedBox(width: 50, child: Text(g.$1, style: const TextStyle(fontSize: 11))),
            Expanded(child: Text(g.$3, style: const TextStyle(fontSize: 11))),
            if (isCurrent) Icon(Icons.arrow_back_ios_rounded, size: 12, color: g.$4),
          ]));
      }).toList()));
  }

  Widget _statCard(String label, String value, Color color) => Container(padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: 0.2))),
    child: Column(children: [
      Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 20)),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 10)),
    ]));

  Widget _sectionHeader(String t) => Row(children: [
    Container(width: 4, height: 18, decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(2))),
    const SizedBox(width: 10),
    Text(t, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 14, fontWeight: FontWeight.bold)),
  ]);
}
