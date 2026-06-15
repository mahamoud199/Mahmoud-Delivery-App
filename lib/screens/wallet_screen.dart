import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/services/currency_service.dart';
import 'package:mahmoud_delivery/services/biometrics_service.dart';

class WalletScreen extends StatefulWidget {
  final AppUser user;
  const WalletScreen({super.key, required this.user});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> with SingleTickerProviderStateMixin {
  final DatabaseHelper _db = DatabaseHelper();
  late TabController _tabCtrl;
  List<Map<String, dynamic>> _transactions = [];
  List<Map<String, dynamic>> _cards = [];
  bool _isLoading = true;
  late AppUser _user;

  // ── Currency Converter state ──
  List<CurrencyRate> _currencies = [];
  String _selectedCurrency = 'USD';
  double? _convertedBalance;
  bool _loadingCurrency = false;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadAll();
    _loadCurrencies();
  }

  @override
  void dispose() { _tabCtrl.dispose(); super.dispose(); }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
    final txns = await _db.getWalletTransactions(_user.id);
    final cards = await _db.getSavedCards(_user.id);
    final freshUser = await _db.getUserById(_user.id);
    if (mounted) {
      setState(() {
      _transactions = txns;
      _cards = cards;
      if (freshUser != null) _user = freshUser;
      _isLoading = false;
    });
    }
    // تحديث التحويل بعد تحديث البيانات
    if (_currencies.isNotEmpty) _convertCurrency(_selectedCurrency);
  }

  Future<void> _loadCurrencies() async {
    final list = await CurrencyService.getSupportedCurrencies();
    if (mounted) {
      setState(() => _currencies = list);
      _convertCurrency(_selectedCurrency);
    }
  }

  Future<void> _convertCurrency(String code) async {
    setState(() { _loadingCurrency = true; _selectedCurrency = code; });
    final result = await CurrencyService.convert(
      amount: _user.walletBalance,
      fromCurrency: 'SDG',
      toCurrency: code,
    );
    if (mounted) setState(() { _convertedBalance = result; _loadingCurrency = false; });
  }

  Future<void> _redeemPoints() async {
    if (_user.loyaltyPoints < 100) {
      _snack('تحتاج إلى 100 نقطة على الأقل', AppTheme.dangerColor);
      return;
    }
    final toRedeem = (_user.loyaltyPoints ~/ 100) * 100;
    final earned = (toRedeem / 100) * 10.0;
    final ok = await _db.redeemLoyaltyPoints(_user.id, toRedeem);
    if (ok && mounted) {
      _snack('✅ تم تحويل $toRedeem نقطة إلى ${earned.toStringAsFixed(0)} ج.س', AppTheme.successColor);
      await _loadAll();
    }
  }

  void _snack(String msg, Color color) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(msg), backgroundColor: color, behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));

  String _fmtDate(String iso) {
    try {
      final d = DateTime.parse(iso);
      final diff = DateTime.now().difference(d);
      if (diff.inMinutes < 1) return 'الآن';
      if (diff.inHours < 1) return 'منذ ${diff.inMinutes} دقيقة';
      if (diff.inDays < 1) return 'منذ ${diff.inHours} ساعة';
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) { return iso; }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('المحفظة والبطاقات'),
        centerTitle: true,
        backgroundColor: Theme.of(context).cardColor,
        elevation: 0,
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadAll)],
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: AppTheme.subTextColor,
          tabs: const [Tab(text: '💰 المحفظة'), Tab(text: '💳 بطاقاتي')],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : TabBarView(
              controller: _tabCtrl,
              children: [_walletTab(), _cardsTab()],
            ),
    );
  }

  // ──────────────────────────────────────────────
  //  TAB 1: المحفظة
  // ──────────────────────────────────────────────
  Widget _walletTab() => RefreshIndicator(
    onRefresh: _loadAll,
    color: AppTheme.primaryColor,
    child: ListView(
      padding: const EdgeInsets.all(20),
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      children: [
        // Balance card
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient(),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 8))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('الرصيد المتاح', style: TextStyle(color: Colors.white70, fontSize: 14)),
              Icon(Icons.account_balance_wallet, color: Colors.white.withValues(alpha: 0.8)),
            ]),
            const SizedBox(height: 10),
            Text('${_user.walletBalance.toStringAsFixed(2)} ج.س',
                style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: _showTopUpDialog,
                icon: const Icon(Icons.add, color: Colors.white, size: 16),
                label: const Text('شحن', style: TextStyle(color: Colors.white)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white38), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              )),
              const SizedBox(width: 10),
              Expanded(child: OutlinedButton.icon(
                onPressed: () => _tabCtrl.animateTo(1),
                icon: const Icon(Icons.credit_card, color: Colors.white, size: 16),
                label: const Text('بطاقاتي', style: TextStyle(color: Colors.white)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white38), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              )),
            ]),
          ]),
        ),
        const SizedBox(height: 16),

        // Loyalty points
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
          ),
          child: Row(children: [
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: const Icon(Icons.stars_rounded, color: Colors.orange, size: 30)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${_user.loyaltyPoints} نقطة ولاء', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 18, fontWeight: FontWeight.bold)),
              Text('100 نقطة = 10 ج.س  •  يمكن تحويل ${(_user.loyaltyPoints ~/ 100) * 10} ج.س', style: const TextStyle(color: AppTheme.subTextColor, fontSize: 11)),
            ])),
            ElevatedButton(
              onPressed: _redeemPoints,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
              child: const Text('تحويل', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ]),
        ),
        const SizedBox(height: 16),

        // ── Currency Converter Card ──
        _CurrencyConverterCard(
          balanceSDG: _user.walletBalance,
          currencies: _currencies,
          selectedCurrency: _selectedCurrency,
          convertedBalance: _convertedBalance,
          isLoading: _loadingCurrency,
          onCurrencyChanged: _convertCurrency,
        ),
        const SizedBox(height: 24),

        // Transactions
        Row(children: [
          Container(width: 4, height: 18, decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 10),
          Text('سجل المعاملات', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 16, fontWeight: FontWeight.bold)),
          const Spacer(),
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
            child: Text('${_transactions.length}', style: const TextStyle(color: AppTheme.primaryColor, fontSize: 11, fontWeight: FontWeight.bold))),
        ]),
        const SizedBox(height: 12),

        if (_transactions.isEmpty)
          Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(children: [
            Icon(Icons.receipt_long_outlined, size: 52, color: Colors.grey.withValues(alpha: 0.4)),
            const SizedBox(height: 10),
            const Text('لا توجد معاملات بعد', style: TextStyle(color: AppTheme.subTextColor)),
          ])))
        else
          ...List.generate(_transactions.length, (i) {
            final t = _transactions[i];
            final isCredit = t['type'] == 'credit';
            final color = isCredit ? AppTheme.successColor : AppTheme.dangerColor;
            final amount = (t['amount'] as num).toDouble();
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(14), border: Border.all(color: Theme.of(context).dividerColor)),
              child: Row(children: [
                Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                  child: Icon(isCredit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded, color: color, size: 18)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t['description'] as String? ?? '', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.w600, fontSize: 13)),
                  Text(_fmtDate(t['created_at'] as String? ?? ''), style: const TextStyle(color: AppTheme.subTextColor, fontSize: 11)),
                ])),
                Text('${isCredit ? '+' : '-'}${amount.toStringAsFixed(0)} ج.س',
                    style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15)),
              ]),
            );
          }),
      ],
    ),
  );

  // ──────────────────────────────────────────────
  //  TAB 2: بطاقاتي
  // ──────────────────────────────────────────────
  Widget _cardsTab() => ListView(
    padding: const EdgeInsets.all(20),
    physics: const BouncingScrollPhysics(),
    children: [
      if (_cards.isEmpty)
        Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: 40), child: Column(children: [
          Icon(Icons.credit_card_off_rounded, size: 70, color: Colors.grey.withValues(alpha: 0.4)),
          const SizedBox(height: 14),
          const Text('لا توجد بطاقات محفوظة', style: TextStyle(color: AppTheme.subTextColor, fontSize: 16)),
          const SizedBox(height: 6),
          const Text('أضف بطاقتك لتسهيل عمليات الدفع', style: TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
        ])))
      else
        ..._cards.map((c) => _buildCardItem(c)),

      const SizedBox(height: 20),
      // Add card button
      ElevatedButton.icon(
        onPressed: _showAddCardSheet,
        icon: const Icon(Icons.add_card_rounded, color: Colors.white),
        label: const Text('ربط بطاقة جديدة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryColor,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blue.withValues(alpha: 0.2))),
        child: const Row(children: [
          Icon(Icons.lock_outline_rounded, size: 16, color: Colors.blue),
          SizedBox(width: 8),
          Expanded(child: Text('بيانات بطاقتك مشفرة ومحمية. لا نحفظ الرقم الكامل.', style: TextStyle(color: Colors.blue, fontSize: 11))),
        ]),
      ),
    ],
  );

  Widget _buildCardItem(Map<String, dynamic> card) {
    final isDefault = card['is_default'] == 1;
    final cardType = card['card_type'] as String? ?? 'visa';
    final isVisa = cardType.toLowerCase() == 'visa';
    final gradient = isVisa
        ? const LinearGradient(colors: [Color(0xFF1A237E), Color(0xFF3949AB)], begin: Alignment.topLeft, end: Alignment.bottomRight)
        : const LinearGradient(colors: [Color(0xFF1B5E20), Color(0xFF388E3C)], begin: Alignment.topLeft, end: Alignment.bottomRight);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      height: 175,
      decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 12, offset: const Offset(0, 6))]),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(cardType.toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 2)),
            Row(children: [
              if (isDefault) Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
                child: const Text('افتراضية', style: TextStyle(color: Colors.white, fontSize: 10)),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white, size: 20),
                onSelected: (v) async {
                  if (v == 'default') {
                    await _db.setDefaultCard(card['id'] as int, _user.id);
                    _snack('تم تعيين البطاقة كافتراضية ✅', AppTheme.successColor);
                    _loadAll();
                  } else if (v == 'delete') {
                    await _db.deleteSavedCard(card['id'] as int);
                    _snack('تم حذف البطاقة', Colors.orange);
                    _loadAll();
                  }
                },
                itemBuilder: (_) => [
                  if (!isDefault) const PopupMenuItem(value: 'default', child: Text('تعيين كافتراضية')),
                  const PopupMenuItem(value: 'delete', child: Text('حذف البطاقة', style: TextStyle(color: Colors.red))),
                ],
              ),
            ]),
          ]),
          Text(card['card_number_masked'] as String? ?? '**** **** **** ****',
              style: const TextStyle(color: Colors.white, fontSize: 18, letterSpacing: 3, fontFamily: 'monospace')),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('CARDHOLDER', style: TextStyle(color: Colors.white54, fontSize: 9)),
              Text((card['card_holder'] as String? ?? '').toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
            ]),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('EXPIRES', style: TextStyle(color: Colors.white54, fontSize: 9)),
              Text('${card['expiry_month']}/${card['expiry_year']}',
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
            ]),
          ]),
        ]),
      ),
    );
  }

  void _showAddCardSheet() {
    final holderCtrl = TextEditingController();
    final numberCtrl = TextEditingController();
    final monthCtrl = TextEditingController();
    final yearCtrl = TextEditingController();
    String cardType = 'visa';
    bool setAsDefault = true;
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheetState) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 20, right: 20, top: 20),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Text('ربط بطاقة جديدة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
              ]),
              const SizedBox(height: 16),

              // Card type toggle
              Row(children: [
                _cardTypeBtn('visa', 'Visa', cardType, (v) => setSheetState(() => cardType = v)),
                const SizedBox(width: 10),
                _cardTypeBtn('mastercard', 'Mastercard', cardType, (v) => setSheetState(() => cardType = v)),
              ]),
              const SizedBox(height: 16),

              TextFormField(
                controller: holderCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: _inputDecor('اسم حامل البطاقة', Icons.person_outline_rounded),
                validator: (v) => (v?.isEmpty ?? true) ? 'مطلوب' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: numberCtrl,
                keyboardType: TextInputType.number,
                maxLength: 16,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _inputDecor('رقم البطاقة (16 رقم)', Icons.credit_card_rounded),
                validator: (v) => (v?.length != 16) ? 'يجب أن يكون 16 رقماً' : null,
              ),
              Row(children: [
                Expanded(child: TextFormField(
                  controller: monthCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 2,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: _inputDecor('الشهر (MM)', Icons.calendar_month_rounded),
                  validator: (v) {
                    final m = int.tryParse(v ?? '');
                    return (m == null || m < 1 || m > 12) ? 'شهر خاطئ' : null;
                  },
                )),
                const SizedBox(width: 12),
                Expanded(child: TextFormField(
                  controller: yearCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 2,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: _inputDecor('السنة (YY)', Icons.event_rounded),
                  validator: (v) => ((v?.length ?? 0) < 2) ? 'مطلوب' : null,
                )),
              ]),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('تعيين كبطاقة افتراضية', style: TextStyle(fontSize: 13)),
                value: setAsDefault,
                activeThumbColor: AppTheme.primaryColor,
                onChanged: (v) => setSheetState(() => setAsDefault = v),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    final masked = '**** **** **** ${numberCtrl.text.substring(12)}';
                    // FIX: Capture navigator from dialog context before async gap
                    final nav = Navigator.of(ctx);
                    await _db.addSavedCard(
                      userId: _user.id,
                      cardHolder: holderCtrl.text.trim(),
                      cardNumberMasked: masked,
                      expiryMonth: monthCtrl.text.padLeft(2, '0'),
                      expiryYear: yearCtrl.text,
                      cardType: cardType,
                      isDefault: setAsDefault,
                    );
                    if (mounted) {
                      nav.pop();
                      _snack('✅ تم ربط البطاقة بنجاح!', AppTheme.successColor);
                      _loadAll();
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  child: const Text('ربط البطاقة', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 20),
            ])),
          ),
        );
      }),
    );
  }

  Widget _cardTypeBtn(String value, String label, String selected, Function(String) onTap) {
    final isSel = value == selected;
    return Expanded(child: GestureDetector(
      onTap: () => onTap(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSel ? AppTheme.primaryColor.withValues(alpha: 0.08) : Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isSel ? AppTheme.primaryColor : Theme.of(context).dividerColor, width: isSel ? 2 : 1),
        ),
        child: Center(child: Text(label, style: TextStyle(color: isSel ? AppTheme.primaryColor : AppTheme.subTextColor, fontWeight: isSel ? FontWeight.bold : FontWeight.normal))),
      ),
    ));
  }

  InputDecoration _inputDecor(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    prefixIcon: Icon(icon, size: 20),
    filled: true,
    fillColor: Theme.of(context).scaffoldBackgroundColor,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Theme.of(context).dividerColor)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Theme.of(context).dividerColor)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
  );

  void _showTopUpDialog() {
    if (_cards.isEmpty) {
      _snack('الرجاء إضافة بطاقة بنكية أولاً', AppTheme.dangerColor);
      _tabCtrl.animateTo(1);
      return;
    }

    final amountCtrl = TextEditingController();
    Map<String, dynamic> selectedCard = _cards.first;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('شحن المحفظة', textAlign: TextAlign.center),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'المبلغ (ج.س)',
                  prefixIcon: const Icon(Icons.money),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<Map<String, dynamic>>(
                initialValue: selectedCard,
                decoration: InputDecoration(
                  labelText: 'اختر البطاقة',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                items: _cards.map((c) => DropdownMenuItem(
                  value: c,
                  child: Text('${c['card_type']} **** ${c['card_number_masked'].toString().substring(c['card_number_masked'].toString().length - 4)}'),
                )).toList(),
                onChanged: (val) { if (val != null) setS(() => selectedCard = val); },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                final amt = double.tryParse(amountCtrl.text);
                if (amt == null || amt <= 0) { _snack('الرجاء إدخال مبلغ صحيح', AppTheme.dangerColor); return; }
                // FIX: Capture navigator before async gap to avoid stale context access
                final nav = Navigator.of(ctx);
                final authenticated = await BiometricsService().authenticate();
                if (!authenticated) { if (mounted) _snack('فشل التحقق من الهوية', AppTheme.dangerColor); return; }
                nav.pop();
                setState(() => _isLoading = true);
                await _db.updateWalletBalance(_user.id, _user.walletBalance + amt);
                await _db.addWalletTransaction(_user.id, 'credit', amt, 'شحن المحفظة عبر البطاقة البنكية');
                _snack('تم شحن المحفظة بنجاح ✅', AppTheme.successColor);
                await _loadAll();
              },
              child: const Text('شحن'),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════
//  بطاقة تحويل العملات (Currency Converter Card)
// ════════════════════════════════════════════════════════
class _CurrencyConverterCard extends StatelessWidget {
  final double balanceSDG;
  final List<CurrencyRate> currencies;
  final String selectedCurrency;
  final double? convertedBalance;
  final bool isLoading;
  final ValueChanged<String> onCurrencyChanged;

  const _CurrencyConverterCard({
    required this.balanceSDG,
    required this.currencies,
    required this.selectedCurrency,
    required this.convertedBalance,
    required this.isLoading,
    required this.onCurrencyChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selected = currencies.firstWhere(
      (c) => c.code == selectedCurrency,
      orElse: () => const CurrencyRate(
        code: 'USD', name: 'دولار أمريكي', flag: '🇺🇸', rateFromUSD: 1.0),
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.07),
            blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── عنوان البطاقة ──
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.currency_exchange_rounded, color: Colors.blue, size: 20),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('تحويل العملات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Text('أسعار الصرف الحية', style: TextStyle(color: AppTheme.subTextColor, fontSize: 11)),
              ],
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(children: [
                Icon(Icons.circle, color: Colors.green, size: 7),
                SizedBox(width: 4),
                Text('مباشر', style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold)),
              ]),
            ),
          ]),
          const SizedBox(height: 16),

          // ── المبلغ الأصلي ──
          Row(children: [
            const Text('🇸🇩', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('الرصيد بالجنيه السوداني', style: TextStyle(color: AppTheme.subTextColor, fontSize: 11)),
              Text(
                '${balanceSDG.toStringAsFixed(2)} ج.س',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ]),
          ]),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Row(children: [
              Expanded(child: Divider()),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Icon(Icons.swap_vert_rounded, color: Colors.blue, size: 20),
              ),
              Expanded(child: Divider()),
            ]),
          ),

          // ── اختيار العملة ──
          Row(children: [
            Expanded(
              child: currencies.isEmpty
                  ? const LinearProgressIndicator()
                  : DropdownButtonFormField<String>(
                      initialValue: selectedCurrency,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Theme.of(context).scaffoldBackgroundColor,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Theme.of(context).dividerColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Theme.of(context).dividerColor),
                        ),
                      ),
                      items: currencies.map((c) => DropdownMenuItem(
                        value: c.code,
                        child: Row(children: [
                          Text(c.flag, style: const TextStyle(fontSize: 18)),
                          const SizedBox(width: 8),
                          Text('${c.code} — ${c.name}',
                            style: const TextStyle(fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ]),
                      )).toList(),
                      onChanged: (v) { if (v != null) onCurrencyChanged(v); },
                    ),
            ),
          ]),
          const SizedBox(height: 14),

          // ── النتيجة ──
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.withValues(alpha: 0.08), Colors.blue.withValues(alpha: 0.03)],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
            ),
            child: Row(children: [
              Text(selected.flag, style: const TextStyle(fontSize: 26)),
              const SizedBox(width: 12),
              Expanded(
                child: isLoading
                    ? const LinearProgressIndicator(color: Colors.blue)
                    : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(
                          convertedBalance != null
                              ? '${convertedBalance!.toStringAsFixed(3)} ${selected.code}'
                              : '—',
                          style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blue),
                        ),
                        Text(
                          selected.name,
                          style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12),
                        ),
                      ]),
              ),
            ]),
          ),
        ],
      ),
    );
  }

}

