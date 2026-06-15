import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';

class OffersScreen extends StatefulWidget {
  const OffersScreen({super.key});

  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<AppOffer> _offers = [];
  List<AppCoupon> _coupons = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final offers = await _dbHelper.getOffers();
    final coupons = await _dbHelper.getCoupons();
    if (mounted) {
      setState(() {
        _offers = offers;
        _coupons = coupons;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('العروض والكوبونات'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadData();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : RefreshIndicator(
              onRefresh: _loadData,
              color: AppTheme.primaryColor,
              child: ListView(
                padding: const EdgeInsets.all(16),
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                children: [
                  if (_offers.isNotEmpty) ...[
                    const Text('العروض النشطة 🔥',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    ..._offers.map((o) => _buildOfferCard(o)),
                    const SizedBox(height: 28),
                  ],
                  if (_coupons.isNotEmpty) ...[
                    const Text('كوبوناتك الخاصة 🎁',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    ..._coupons.map((c) => _buildCouponCard(c)),
                  ],
                  if (_offers.isEmpty && _coupons.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 80),
                        child: Column(children: [
                          ShaderMask(
                            shaderCallback: (b) => AppTheme.primaryGradient().createShader(b),
                            child: const Icon(Icons.local_offer_outlined, size: 72, color: Colors.white),
                          ),
                          const SizedBox(height: 16),
                          const Text('لا توجد عروض حالياً',
                            style: TextStyle(color: AppTheme.subTextColor, fontSize: 16)),
                        ]),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildOfferCard(AppOffer offer) {
    final colors = offer.gradientColors.split(',')
        .map((c) => Color(int.parse(c.trim()))).toList();
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.4), blurRadius: 15, offset: const Offset(0, 8))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.local_offer_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          if (offer.countdown.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                const Icon(Icons.access_time, color: Colors.white, size: 12),
                const SizedBox(width: 4),
                Text(offer.countdown, style: const TextStyle(color: Colors.white, fontSize: 11)),
              ]),
            ),
        ]),
        const SizedBox(height: 14),
        Text(offer.title, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
        if (offer.subtitle.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(offer.subtitle, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4)),
        ],
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: const Text('أضف منتجات للسلة أولاً ثم استخدم الكوبون في الدفع!'),
              backgroundColor: colors.first,
              behavior: SnackBarBehavior.floating,
            ));
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: colors.first,
            elevation: 0,
            minimumSize: const Size(double.infinity, 42),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('استخدم الآن', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ]),
    );
  }

  Widget _buildCouponCard(AppCoupon coupon) {
    final clr = Color(int.parse(coupon.color));
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: clr.withValues(alpha: 0.3)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: clr.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
          child: Icon(Icons.confirmation_number_rounded, color: clr, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: clr.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8),
              border: Border.all(color: clr.withValues(alpha: 0.3))),
            child: Text(coupon.code, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold,
              letterSpacing: 1.5, color: clr, fontFamily: 'monospace')),
          ),
          const SizedBox(height: 6),
          Text(coupon.discount, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 13)),
        ])),
        GestureDetector(
          onTap: () {
            Clipboard.setData(ClipboardData(text: coupon.code));
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('تم نسخ الكود: ${coupon.code} 📋'),
              backgroundColor: clr,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ));
          },
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: clr.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(Icons.copy_rounded, color: clr, size: 20),
          ),
        ),
      ]),
    );
  }
}
