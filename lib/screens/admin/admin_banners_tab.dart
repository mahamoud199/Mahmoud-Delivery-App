import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:image_picker/image_picker.dart';

class AdminBannersTab extends StatefulWidget {
  final List<BannerOffer> banners;
  final DatabaseHelper dbHelper;
  final VoidCallback onRefresh;
  final Function(String, {bool isError}) showSnack;

  const AdminBannersTab({
    super.key,
    required this.banners,
    required this.dbHelper,
    required this.onRefresh,
    required this.showSnack,
  });

  @override
  State<AdminBannersTab> createState() => _AdminBannersTabState();
}

class _AdminBannersTabState extends State<AdminBannersTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<AppOffer> _offers = [];
  List<AppCoupon> _coupons = [];
  bool _loadingOffers = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadOffersAndCoupons();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadOffersAndCoupons() async {
    final offers = await widget.dbHelper.getOffers();
    final coupons = await widget.dbHelper.getCoupons();
    if (mounted) {
      setState(() {
        _offers = offers;
        _coupons = coupons;
        _loadingOffers = false;
      });
    }
  }

  // ─── Banner Dialogs ───────────────────────────────────────────
  void _showAddBannerDialog() {
    final titleCtrl = TextEditingController();
    final imageCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return _buildFormDialog(
          title: 'إضافة بانر جديد',
          icon: Icons.image_rounded,
          fields: [
            _buildDialogField(titleCtrl, 'عنوان البانر', Icons.title),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _buildDialogField(imageCtrl, 'رابط الصورة أو مسارها', Icons.link)),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.photo_library, color: AppTheme.primaryColor),
                    onPressed: () async {
                      final picker = ImagePicker();
                      final image = await picker.pickImage(source: ImageSource.gallery);
                      if (image != null) {
                        setS(() {
                          imageCtrl.text = image.path;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
          onSave: () async {
            if (titleCtrl.text.trim().isEmpty || imageCtrl.text.trim().isEmpty) {
              widget.showSnack('يرجى تعبئة جميع الحقول', isError: true);
              return;
            }
            await widget.dbHelper.addBanner(BannerOffer(
              id: 'banner_${DateTime.now().millisecondsSinceEpoch}',
              title: titleCtrl.text.trim(),
              imageUrl: imageCtrl.text.trim(),
            ));
            widget.onRefresh();
            if (ctx.mounted) Navigator.pop(ctx);
            widget.showSnack('تم إضافة البانر بنجاح');
          },
        );
      }),
    );
  }

  // ─── Offer Dialogs ────────────────────────────────────────────
  void _showAddOfferDialog({AppOffer? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subtitleCtrl = TextEditingController(text: existing?.subtitle ?? '');
    final countdownCtrl = TextEditingController(text: existing?.countdown ?? '');
    String gradientColors = existing?.gradientColors ?? '0xFFFF6B35,0xFFFF3B6A';

    final gradientOptions = [
      {'label': 'برتقالي - أحمر', 'value': '0xFFFF6B35,0xFFFF3B6A'},
      {'label': 'أخضر - زمردي', 'value': '0xFF11998E,0xFF38EF7D'},
      {'label': 'أزرق - بنفسجي', 'value': '0xFF4776E6,0xFF8E54E9'},
      {'label': 'ذهبي - برتقالي', 'value': '0xFFF7971E,0xFFFFD200'},
      {'label': 'وردي - أرجواني', 'value': '0xFFFC466B,0xFF3F5EFB'},
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return _buildFormDialog(
          title: existing == null ? 'إضافة عرض جديد' : 'تعديل العرض',
          icon: Icons.local_offer_rounded,
          fields: [
            _buildDialogField(titleCtrl, 'عنوان العرض', Icons.title),
            const SizedBox(height: 12),
            _buildDialogField(subtitleCtrl, 'التفاصيل / الكود', Icons.info_outline),
            const SizedBox(height: 12),
            _buildDialogField(countdownCtrl, 'مدة العرض (مثال: ينتهي غداً)', Icons.timer_outlined),
            const SizedBox(height: 12),
            const Text('لون التدرج:', style: TextStyle(color: AppTheme.subTextColor, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: gradientOptions.map((g) {
                final isSelected = gradientColors == g['value'];
                final colors = (g['value'] as String).split(',')
                    .map((c) => Color(int.parse(c))).toList();
                return GestureDetector(
                  onTap: () => setS(() => gradientColors = g['value'] as String),
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: colors),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? Colors.white : Colors.transparent, width: 3,
                      ),
                      boxShadow: isSelected ? [BoxShadow(color: colors.first.withValues(alpha: 0.5), blurRadius: 8)] : null,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          onSave: () async {
            if (titleCtrl.text.trim().isEmpty) {
              widget.showSnack('يرجى إدخال عنوان العرض', isError: true);
              return;
            }
            final offer = AppOffer(
              id: existing?.id ?? 'offer_${DateTime.now().millisecondsSinceEpoch}',
              title: titleCtrl.text.trim(),
              subtitle: subtitleCtrl.text.trim(),
              countdown: countdownCtrl.text.trim(),
              gradientColors: gradientColors,
            );
            if (existing == null) {
              await widget.dbHelper.addOffer(offer);
              widget.showSnack('تم إضافة العرض بنجاح');
            } else {
              await widget.dbHelper.updateOffer(offer);
              widget.showSnack('تم تعديل العرض بنجاح');
            }
            await _loadOffersAndCoupons();
            if (ctx.mounted) Navigator.pop(ctx);
          },
        );
      }),
    );
  }

  // ─── Coupon Dialogs ───────────────────────────────────────────
  void _showAddCouponDialog({AppCoupon? existing}) {
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final discountCtrl = TextEditingController(text: existing?.discount ?? '');
    String color = existing?.color ?? '0xFFE53935';

    final colorOptions = [
      {'label': 'أحمر', 'value': '0xFFE53935'},
      {'label': 'أخضر', 'value': '0xFF00897B'},
      {'label': 'بنفسجي', 'value': '0xFF7B1FA2'},
      {'label': 'أزرق', 'value': '0xFF1565C0'},
      {'label': 'برتقالي', 'value': '0xFFE65100'},
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return _buildFormDialog(
          title: existing == null ? 'إضافة كوبون خصم' : 'تعديل الكوبون',
          icon: Icons.confirmation_number_rounded,
          fields: [
            _buildDialogField(
              codeCtrl, 'كود الخصم (بالحروف الكبيرة)', Icons.code,
              inputFormatters: [UpperCaseTextFormatter()],
            ),
            const SizedBox(height: 12),
            _buildDialogField(discountCtrl, 'قيمة الخصم (مثال: خصم 20 جنيه)', Icons.discount_outlined),
            const SizedBox(height: 12),
            const Text('لون الكوبون:', style: TextStyle(color: AppTheme.subTextColor, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: colorOptions.map((c) {
                final isSelected = color == c['value'];
                final clr = Color(int.parse(c['value'] as String));
                return GestureDetector(
                  onTap: () => setS(() => color = c['value'] as String),
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: clr,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? Colors.white : Colors.transparent, width: 3,
                      ),
                      boxShadow: isSelected ? [BoxShadow(color: clr.withValues(alpha: 0.5), blurRadius: 8)] : null,
                    ),
                    child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
                  ),
                );
              }).toList(),
            ),
          ],
          onSave: () async {
            if (codeCtrl.text.trim().isEmpty || discountCtrl.text.trim().isEmpty) {
              widget.showSnack('يرجى تعبئة جميع الحقول', isError: true);
              return;
            }
            final coupon = AppCoupon(
              id: existing?.id ?? 'coupon_${DateTime.now().millisecondsSinceEpoch}',
              code: codeCtrl.text.trim().toUpperCase(),
              discount: discountCtrl.text.trim(),
              color: color,
            );
            if (existing == null) {
              await widget.dbHelper.addCoupon(coupon);
              widget.showSnack('تم إضافة الكوبون بنجاح');
            } else {
              await widget.dbHelper.updateCoupon(coupon);
              widget.showSnack('تم تعديل الكوبون بنجاح');
            }
            await _loadOffersAndCoupons();
            if (ctx.mounted) Navigator.pop(ctx);
          },
        );
      }),
    );
  }

  void _confirmDelete({required String id, required bool isOffer, bool isBanner = false}) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('تأكيد الحذف'),
        content: const Text('هل أنت متأكد من حذف هذا العنصر؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerColor),
            onPressed: () async {
              Navigator.pop(ctx);
              if (isBanner) {
                await widget.dbHelper.deleteBanner(id);
                widget.onRefresh();
              } else if (isOffer) {
                await widget.dbHelper.deleteOffer(id);
                await _loadOffersAndCoupons();
              } else {
                await widget.dbHelper.deleteCoupon(id);
                await _loadOffersAndCoupons();
              }
              widget.showSnack('تم الحذف بنجاح');
            },
            child: const Text('حذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: Theme.of(context).cardColor,
          child: TabBar(
            controller: _tabController,
            labelColor: AppTheme.primaryColor,
            unselectedLabelColor: AppTheme.subTextColor,
            indicatorColor: AppTheme.primaryColor,
            tabs: const [
              Tab(icon: Icon(Icons.image_rounded, size: 18), text: 'البانرات'),
              Tab(icon: Icon(Icons.local_offer_rounded, size: 18), text: 'العروض'),
              Tab(icon: Icon(Icons.confirmation_number_rounded, size: 18), text: 'الكوبونات'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildBannersTab(),
              _buildOffersTab(),
              _buildCouponsTab(),
            ],
          ),
        ),
      ],
    );
  }

  // ─── Banners Tab ───────────────────────────────────────────────
  Widget _buildBannersTab() {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: widget.banners.isEmpty
          ? _emptyState(Icons.image_not_supported_rounded, 'لا توجد بانرات')
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: widget.banners.length,
              itemBuilder: (ctx, i) {
                final b = widget.banners[i];
                return _buildBannerCard(b);
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddBannerDialog,
        backgroundColor: AppTheme.primaryColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('بانر جديد', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildBannerCard(BannerOffer b) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Image.network(
              b.imageUrl,
              height: 140, width: double.infinity, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 140, color: Colors.grey[200],
                child: const Icon(Icons.image_not_supported, size: 48, color: Colors.grey),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(child: Text(b.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14))),
                IconButton(
                  icon: const Icon(Icons.delete_rounded, color: AppTheme.dangerColor),
                  onPressed: () => _confirmDelete(id: b.id, isOffer: false, isBanner: true),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Offers Tab ────────────────────────────────────────────────
  Widget _buildOffersTab() {
    if (_loadingOffers) return const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor));
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _offers.isEmpty
          ? _emptyState(Icons.local_offer_outlined, 'لا توجد عروض')
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: _offers.length,
              itemBuilder: (ctx, i) => _buildOfferCard(_offers[i]),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddOfferDialog(),
        backgroundColor: AppTheme.primaryColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('عرض جديد', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildOfferCard(AppOffer offer) {
    final colors = offer.gradientColors.split(',')
        .map((c) => Color(int.parse(c.trim()))).toList();
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(offer.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
            _iconBtn(Icons.edit_rounded, () => _showAddOfferDialog(existing: offer)),
            const SizedBox(width: 4),
            _iconBtn(Icons.delete_rounded, () => _confirmDelete(id: offer.id, isOffer: true)),
          ]),
          if (offer.subtitle.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(offer.subtitle, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ],
          if (offer.countdown.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.timer_outlined, color: Colors.white60, size: 14),
              const SizedBox(width: 4),
              Text(offer.countdown, style: const TextStyle(color: Colors.white60, fontSize: 12)),
            ]),
          ],
        ],
      ),
    );
  }

  // ─── Coupons Tab ───────────────────────────────────────────────
  Widget _buildCouponsTab() {
    if (_loadingOffers) return const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor));
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _coupons.isEmpty
          ? _emptyState(Icons.confirmation_number_outlined, 'لا توجد كوبونات')
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: _coupons.length,
              itemBuilder: (ctx, i) => _buildCouponCard(_coupons[i]),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddCouponDialog(),
        backgroundColor: AppTheme.primaryColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('كوبون جديد', style: TextStyle(color: Colors.white)),
      ),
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
        border: Border.all(color: clr.withValues(alpha: 0.4)),
        boxShadow: [BoxShadow(color: clr.withValues(alpha: 0.06), blurRadius: 8)],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: clr.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.confirmation_number_rounded, color: clr, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: clr.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
              child: Text(coupon.code, style: TextStyle(color: clr, fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 1.5)),
            ),
            const SizedBox(height: 4),
            Text(coupon.discount, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
          ])),
          Row(children: [
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: coupon.code));
                widget.showSnack('تم نسخ الكود: ${coupon.code}');
              },
              child: Icon(Icons.copy_rounded, color: clr, size: 20),
            ),
            const SizedBox(width: 8),
            _iconBtn(Icons.edit_rounded, () => _showAddCouponDialog(existing: coupon)),
            const SizedBox(width: 4),
            _iconBtn(Icons.delete_rounded, () => _confirmDelete(id: coupon.id, isOffer: false)),
          ]),
        ],
      ),
    );
  }

  // ─── Helpers ───────────────────────────────────────────────────
  Widget _iconBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, color: Colors.white, size: 16),
      ),
    );
  }

  Widget _emptyState(IconData icon, String msg) {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      ShaderMask(
        shaderCallback: (b) => AppTheme.primaryGradient().createShader(b),
        child: Icon(icon, size: 64, color: Colors.white),
      ),
      const SizedBox(height: 16),
      Text(msg, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 15)),
    ]));
  }

  Widget _buildDialogField(TextEditingController ctrl, String label, IconData icon,
      {List<TextInputFormatter>? inputFormatters}) {
    return TextField(
      controller: ctrl,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: Theme.of(context).scaffoldBackgroundColor,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryColor),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }

  Widget _buildFormDialog({
    required String title,
    required IconData icon,
    required List<Widget> fields,
    required VoidCallback onSave,
  }) {
    return Dialog(
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(height: 16),
          Text(title, style: TextStyle(
            color: Theme.of(context).textTheme.bodyLarge!.color,
            fontWeight: FontWeight.bold, fontSize: 18,
          )),
          const SizedBox(height: 20),
          ...fields,
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('إلغاء'),
            )),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton(
              onPressed: onSave,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('حفظ', style: TextStyle(fontWeight: FontWeight.bold)),
            )),
          ]),
        ]),
      ),
    );
  }
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
