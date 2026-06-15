import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:intl/intl.dart';

/// ══════════════════════════════════════════════════════════════
///  تبويب التحليلات التنبؤية للمبيعات — Predictive Analytics
/// ══════════════════════════════════════════════════════════════
class AdminAnalyticsTab extends StatefulWidget {
  final DatabaseHelper dbHelper;
  const AdminAnalyticsTab({super.key, required this.dbHelper});

  @override
  State<AdminAnalyticsTab> createState() => _AdminAnalyticsTabState();
}

class _AdminAnalyticsTabState extends State<AdminAnalyticsTab>
    with SingleTickerProviderStateMixin {
  List<SalesData> _historicSales = [];
  List<SalesData> _predictedSales = [];
  List<HourlyData> _hourlyData = [];
  bool _isLoading = true;

  late AnimationController _animController;
  late Animation<double> _animValue;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _animValue = CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic);
    _loadData();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final historic = await widget.dbHelper.getSalesByDay(days: 14);
    final predicted = await widget.dbHelper.getPredictedSales(futureDays: 7);
    final hourly = await widget.dbHelper.getSalesByHour();
    if (mounted) {
      setState(() {
        _historicSales = historic;
        _predictedSales = predicted;
        _hourlyData = hourly;
        _isLoading = false;
      });
      _animController.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryColor),
      );
    }

    // Compute KPIs
    final totalSales = _historicSales.fold<double>(0, (s, d) => s + d.totalSales);
    final totalOrders = _historicSales.fold<int>(0, (s, d) => s + d.orderCount);
    final avgOrderValue = totalOrders > 0 ? totalSales / totalOrders : 0.0;
    final bestDay = _historicSales.isNotEmpty
        ? _historicSales.reduce((a, b) => a.totalSales > b.totalSales ? a : b)
        : null;
    final tomorrowPrediction = _predictedSales.isNotEmpty ? _predictedSales.first : null;

    // Trend calculation
    double trendPercent = 0;
    if (_historicSales.length >= 2) {
      final lastWeek = _historicSales.take(7).fold<double>(0, (s, d) => s + d.totalSales);
      final thisWeek = _historicSales.skip(7).fold<double>(0, (s, d) => s + d.totalSales);
      if (lastWeek > 0) trendPercent = ((thisWeek - lastWeek) / lastWeek) * 100;
    }

    // Peak hour
    final peakHour = _hourlyData.reduce((a, b) => a.orderCount > b.orderCount ? a : b);

    return AnimatedBuilder(
      animation: _animValue,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
          physics: const BouncingScrollPhysics(),
          children: [
            // Header
            _sectionHeader(context, '📈 التحليلات التنبؤية للمبيعات'),
            const SizedBox(height: 6),
            Text('تحليل ذكي يعتمد على بيانات آخر 14 يوم لتوقع المبيعات',
                style: TextStyle(color: Colors.grey[500], fontSize: 12)),
            const SizedBox(height: 16),

            // KPI Cards Row 1
            Row(children: [
              Expanded(child: _kpiCard(
                title: 'إجمالي المبيعات',
                value: '${totalSales.toStringAsFixed(0)} ج.س',
                icon: Icons.monetization_on_rounded,
                gradient: AppTheme.primaryGradient(),
                trend: trendPercent,
              )),
              const SizedBox(width: 12),
              Expanded(child: _kpiCard(
                title: 'متوسط قيمة الطلب',
                value: '${avgOrderValue.toStringAsFixed(1)} ج.س',
                icon: Icons.receipt_long_rounded,
                gradient: AppTheme.successGradient(),
              )),
            ]),
            const SizedBox(height: 12),

            // KPI Cards Row 2
            Row(children: [
              Expanded(child: _kpiCard(
                title: 'أعلى يوم مبيعات',
                value: bestDay != null ? DateFormat('E d/M', 'ar').format(bestDay.date) : '-',
                subtitle: bestDay != null ? '${bestDay.totalSales.toStringAsFixed(0)} ج.س' : '',
                icon: Icons.emoji_events_rounded,
                gradient: AppTheme.warningGradient(),
              )),
              const SizedBox(width: 12),
              Expanded(child: _kpiCard(
                title: 'توقع الغد',
                value: tomorrowPrediction != null
                    ? '${tomorrowPrediction.totalSales.toStringAsFixed(0)} ج.س'
                    : '-',
                subtitle: tomorrowPrediction != null ? '~${tomorrowPrediction.orderCount} طلب' : '',
                icon: Icons.auto_graph_rounded,
                gradient: AppTheme.dangerGradient(),
              )),
            ]),
            const SizedBox(height: 24),

            // Sales Trend Chart
            _sectionHeader(context, '📊 اتجاه المبيعات (14 يوم + 7 توقع)'),
            const SizedBox(height: 12),
            _glassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    _legendDot(AppTheme.primaryColor, 'مبيعات فعلية'),
                    const SizedBox(width: 16),
                    _legendDot(Colors.orange, 'توقعات'),
                  ]),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 220,
                    child: CustomPaint(
                      size: const Size(double.infinity, 220),
                      painter: _SalesChartPainter(
                        historic: _historicSales,
                        predicted: _predictedSales,
                        animProgress: _animValue.value,
                        isDark: Theme.of(context).brightness == Brightness.dark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Hourly Distribution
            _sectionHeader(context, '⏰ أوقات الذروة اليومية'),
            const SizedBox(height: 12),
            _glassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: AppTheme.warningGradient(),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '🔥 أعلى ذروة: ${peakHour.hour}:00 — ${peakHour.orderCount} طلب',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 180,
                    child: CustomPaint(
                      size: const Size(double.infinity, 180),
                      painter: _HourlyBarPainter(
                        data: _hourlyData,
                        animProgress: _animValue.value,
                        isDark: Theme.of(context).brightness == Brightness.dark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Insights & Recommendations
            _sectionHeader(context, '💡 توصيات ذكية للمطاعم'),
            const SizedBox(height: 12),
            _insightCard(
              icon: Icons.inventory_2_rounded,
              color: AppTheme.primaryColor,
              title: 'تجهيز المخزون',
              body: 'بناءً على التحليل، ننصح بزيادة المخزون يوم ${_predictedSales.isNotEmpty ? DateFormat('EEEE', 'ar').format(_predictedSales.reduce((a, b) => a.totalSales > b.totalSales ? a : b).date) : "الجمعة"} حيث من المتوقع أن تصل المبيعات إلى ${_predictedSales.isNotEmpty ? _predictedSales.reduce((a, b) => a.totalSales > b.totalSales ? a : b).totalSales.toStringAsFixed(0) : "0"} ج.س',
            ),
            const SizedBox(height: 8),
            _insightCard(
              icon: Icons.schedule_rounded,
              color: AppTheme.warningColor,
              title: 'ساعات العمل المثلى',
              body: 'أوقات الذروة بين ${peakHour.hour > 2 ? peakHour.hour - 2 : 0}:00 و ${peakHour.hour + 2}:00 — ننصح بتوفير عدد أكبر من السائقين خلالها',
            ),
            const SizedBox(height: 8),
            _insightCard(
              icon: Icons.trending_up_rounded,
              color: trendPercent >= 0 ? AppTheme.successColor : AppTheme.dangerColor,
              title: 'اتجاه المبيعات',
              body: trendPercent >= 0
                  ? 'المبيعات في ارتفاع بنسبة ${trendPercent.toStringAsFixed(1)}% مقارنة بالأسبوع الماضي 🎉'
                  : 'المبيعات انخفضت بنسبة ${trendPercent.abs().toStringAsFixed(1)}% — ننصح بإطلاق عروض ترويجية',
            ),
          ],
        );
      },
    );
  }

  Widget _kpiCard({
    required String title,
    required String value,
    required IconData icon,
    required LinearGradient gradient,
    String? subtitle,
    double? trend,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: gradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 16),
            ),
            const Spacer(),
            if (trend != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (trend >= 0 ? AppTheme.successColor : AppTheme.dangerColor).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(
                    trend >= 0 ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                    size: 12,
                    color: trend >= 0 ? AppTheme.successColor : AppTheme.dangerColor,
                  ),
                  Text('${trend.abs().toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: trend >= 0 ? AppTheme.successColor : AppTheme.dangerColor,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      )),
                ]),
              ),
          ]),
          const SizedBox(height: 10),
          Text(title, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
          const SizedBox(height: 2),
          ShaderMask(
            shaderCallback: (b) => gradient.createShader(b),
            child: Text(value,
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          if (subtitle != null && subtitle.isNotEmpty)
            Text(subtitle, style: TextStyle(color: Colors.grey[400], fontSize: 10)),
        ],
      ),
    );
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: child,
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 10, height: 10,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
      ),
      const SizedBox(width: 6),
      Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
    ]);
  }

  Widget _insightCard({
    required IconData icon,
    required Color color,
    required String title,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(
                color: Theme.of(context).textTheme.bodyLarge!.color!,
                fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 4),
            Text(body, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
          ],
        )),
      ]),
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Row(children: [
      Container(
        width: 4, height: 20,
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient(),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 10),
      Text(title, style: TextStyle(
          color: Theme.of(context).textTheme.bodyLarge!.color!,
          fontSize: 16, fontWeight: FontWeight.bold)),
    ]);
  }
}

// ══════════════════════════════════════════════════════════════════════
//  Custom Painter: Sales Line Chart
// ══════════════════════════════════════════════════════════════════════
class _SalesChartPainter extends CustomPainter {
  final List<SalesData> historic;
  final List<SalesData> predicted;
  final double animProgress;
  final bool isDark;

  _SalesChartPainter({
    required this.historic,
    required this.predicted,
    required this.animProgress,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (historic.isEmpty) return;

    final allData = [...historic, ...predicted];
    if (allData.isEmpty) return;

    final maxVal = allData.map((d) => d.totalSales).reduce(math.max);
    final minVal = allData.map((d) => d.totalSales).reduce(math.min);
    final range = maxVal - minVal;
    final safeRange = range == 0 ? 1.0 : range;

    const chartLeft = 50.0;
    final chartRight = size.width - 16;
    const chartTop = 10.0;
    final chartBottom = size.height - 30.0;
    final chartW = chartRight - chartLeft;
    final chartH = chartBottom - chartTop;

    // Grid lines
    final gridPaint = Paint()
      ..color = (isDark ? Colors.white12 : Colors.grey[200]!)
      ..strokeWidth = 0.5;
    final labelStyle = TextStyle(color: Colors.grey[500], fontSize: 9);

    for (int i = 0; i <= 4; i++) {
      final y = chartTop + (chartH / 4) * i;
      canvas.drawLine(Offset(chartLeft, y), Offset(chartRight, y), gridPaint);
      final val = maxVal - (range / 4) * i;
      final tp = TextPainter(
        text: TextSpan(text: val.toStringAsFixed(0), style: labelStyle),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(chartLeft - tp.width - 6, y - tp.height / 2));
    }

    // Helper to get point
    Offset getPoint(int index) {
      final x = chartLeft + (chartW / (allData.length - 1)) * index;
      final normalized = (allData[index].totalSales - minVal) / safeRange;
      final y = chartBottom - (normalized * chartH);
      return Offset(x, y);
    }

    // Draw historic line
    final historicPath = Path();
    final fillPath = Path();
    for (int i = 0; i < historic.length; i++) {
      final pt = getPoint(i);
      final animPt = Offset(pt.dx, chartBottom + (pt.dy - chartBottom) * animProgress);
      if (i == 0) {
        historicPath.moveTo(animPt.dx, animPt.dy);
        fillPath.moveTo(animPt.dx, chartBottom);
        fillPath.lineTo(animPt.dx, animPt.dy);
      } else {
        historicPath.lineTo(animPt.dx, animPt.dy);
        fillPath.lineTo(animPt.dx, animPt.dy);
      }
    }

    // Fill gradient under historic line
    final lastHistoricPt = getPoint(historic.length - 1);
    fillPath.lineTo(lastHistoricPt.dx, chartBottom);
    fillPath.close();
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppTheme.primaryColor.withValues(alpha: 0.3 * animProgress),
          AppTheme.primaryColor.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(chartLeft, chartTop, chartW, chartH));
    canvas.drawPath(fillPath, fillPaint);

    // Historic line stroke
    final linePaint = Paint()
      ..color = AppTheme.primaryColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(historicPath, linePaint);

    // Draw predicted line (dashed)
    if (predicted.isNotEmpty) {
      final predPaint = Paint()
        ..color = Colors.orange
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      final predPath = Path();
      final startIdx = historic.length - 1;
      for (int i = startIdx; i < allData.length; i++) {
        final pt = getPoint(i);
        final animPt = Offset(pt.dx, chartBottom + (pt.dy - chartBottom) * animProgress);
        if (i == startIdx) {
          predPath.moveTo(animPt.dx, animPt.dy);
        } else {
          predPath.lineTo(animPt.dx, animPt.dy);
        }
      }

      // Draw dashed
      final dashPath = _createDashedPath(predPath, 8, 4);
      canvas.drawPath(dashPath, predPaint);

      // Fill under prediction
      final predFillPath = Path();
      for (int i = startIdx; i < allData.length; i++) {
        final pt = getPoint(i);
        final animPt = Offset(pt.dx, chartBottom + (pt.dy - chartBottom) * animProgress);
        if (i == startIdx) {
          predFillPath.moveTo(animPt.dx, chartBottom);
          predFillPath.lineTo(animPt.dx, animPt.dy);
        } else {
          predFillPath.lineTo(animPt.dx, animPt.dy);
        }
      }
      final lastPredPt = getPoint(allData.length - 1);
      predFillPath.lineTo(lastPredPt.dx, chartBottom);
      predFillPath.close();
      final predFillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.orange.withValues(alpha: 0.2 * animProgress),
            Colors.orange.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(chartLeft, chartTop, chartW, chartH));
      canvas.drawPath(predFillPath, predFillPaint);
    }

    // Draw dots
    for (int i = 0; i < allData.length; i++) {
      final pt = getPoint(i);
      final animPt = Offset(pt.dx, chartBottom + (pt.dy - chartBottom) * animProgress);
      final isPred = i >= historic.length;
      final dotColor = isPred ? Colors.orange : AppTheme.primaryColor;
      canvas.drawCircle(animPt, 4, Paint()..color = dotColor);
      canvas.drawCircle(animPt, 2, Paint()..color = Colors.white);
    }

    // X-axis labels (every other)
    for (int i = 0; i < allData.length; i += 2) {
      final pt = getPoint(i);
      final dateStr = DateFormat('d/M').format(allData[i].date);
      final tp = TextPainter(
        text: TextSpan(text: dateStr, style: labelStyle),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pt.dx - tp.width / 2, chartBottom + 8));
    }
  }

  Path _createDashedPath(Path source, double dashLen, double gapLen) {
    final result = Path();
    for (final metric in source.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = math.min(distance + dashLen, metric.length);
        result.addPath(metric.extractPath(distance, end), Offset.zero);
        distance = end + gapLen;
      }
    }
    return result;
  }

  @override
  bool shouldRepaint(covariant _SalesChartPainter old) =>
      old.animProgress != animProgress;
}

// ══════════════════════════════════════════════════════════════════════
//  Custom Painter: Hourly Bar Chart
// ══════════════════════════════════════════════════════════════════════
class _HourlyBarPainter extends CustomPainter {
  final List<HourlyData> data;
  final double animProgress;
  final bool isDark;

  _HourlyBarPainter({
    required this.data,
    required this.animProgress,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final maxCount = data.map((d) => d.orderCount).reduce(math.max);
    final safeMax = maxCount == 0 ? 1 : maxCount;

    const chartLeft = 30.0;
    final chartRight = size.width - 8;
    const chartTop = 8.0;
    final chartBottom = size.height - 25.0;
    final chartH = chartBottom - chartTop;
    final chartW = chartRight - chartLeft;
    final barW = (chartW / 24) * 0.7;
    final gap = (chartW / 24) * 0.3;

    final labelStyle = TextStyle(color: Colors.grey[500], fontSize: 8);

    // Grid
    final gridPaint = Paint()
      ..color = (isDark ? Colors.white10 : Colors.grey[200]!)
      ..strokeWidth = 0.5;
    for (int i = 0; i <= 3; i++) {
      final y = chartTop + (chartH / 3) * i;
      canvas.drawLine(Offset(chartLeft, y), Offset(chartRight, y), gridPaint);
    }

    // Bars
    for (int i = 0; i < 24; i++) {
      final d = data[i];
      final normalized = d.orderCount / safeMax;
      final barH = normalized * chartH * animProgress;
      final x = chartLeft + (chartW / 24) * i + gap / 2;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, chartBottom - barH, barW, barH),
        const Radius.circular(3),
      );

      // Color based on intensity
      Color barColor;
      if (normalized > 0.75) {
        barColor = AppTheme.dangerColor;
      } else if (normalized > 0.5) {
        barColor = AppTheme.warningColor;
      } else if (normalized > 0.25) {
        barColor = AppTheme.primaryColor;
      } else {
        barColor = AppTheme.primaryColor.withValues(alpha: 0.4);
      }

      final barPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [barColor, barColor.withValues(alpha: 0.6)],
        ).createShader(rect.outerRect);

      canvas.drawRRect(rect, barPaint);

      // Labels every 3 hours
      if (i % 3 == 0) {
        final tp = TextPainter(
          text: TextSpan(text: '$i:00', style: labelStyle),
          textDirection: ui.TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x + barW / 2 - tp.width / 2, chartBottom + 6));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HourlyBarPainter old) =>
      old.animProgress != animProgress;
}
