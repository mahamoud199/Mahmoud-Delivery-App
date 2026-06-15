import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/services/cart_provider.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/screens/wallet_screen.dart';
import 'package:mahmoud_delivery/screens/order_tracking_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final double totalAmount;

  const CheckoutScreen({super.key, required this.totalAmount});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String _selectedPaymentMethod = 'card';
  double _discount = 0.0;
  double _tip = 0.0;
  bool _isPlacingOrder = false;

  final _promoController = TextEditingController();
  final _dbHelper = DatabaseHelper();
  AppUser? _appUser;
  bool _hasSavedCard = false;
  Map<String, dynamic>? _savedCard;

  final double _deliveryFee = 15.0;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final profile = await _dbHelper.getUserProfile();
    if (profile != null) {
      final user = await _dbHelper.getUserById(profile['uid']);
      final cards = await _dbHelper.getSavedCards(profile['uid']);
      if (mounted) {
        setState(() {
          _appUser = user;
          _hasSavedCard = cards.isNotEmpty;
          if (_hasSavedCard) _savedCard = cards.first;
        });
      }
    }
  }

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  void _applyPromo() {
    final code = _promoController.text.toUpperCase().trim();
    double newDiscount = 0.0;
    String message = '';
    Color color = AppTheme.dangerColor;

    if (code == 'DISCOUNT50') {
      newDiscount = widget.totalAmount * 0.5;
      message = 'تم تطبيق خصم 50%! 🎉';
      color = AppTheme.successColor;
    } else if (code == 'MAHMOUD2026') {
      newDiscount = 20.0;
      message = 'تم تطبيق كوبون - خصم 20 ج.س! 🎉';
      color = AppTheme.successColor;
    } else if (code == 'FREE_DELIVERY') {
      newDiscount = _deliveryFee;
      message = 'تم تطبيق توصيل مجاني! 🎉';
      color = AppTheme.successColor;
    } else if (code.isEmpty) {
      message = 'الرجاء إدخال رمز الكوبون';
    } else {
      message = 'كوبون غير صالح ❌';
    }

    setState(() => _discount = newDiscount);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _placeOrder() async {
    setState(() => _isPlacingOrder = true);

    try {
      final userId = _appUser?.id ?? 'cust_1'; // المستخدم الحالي من الجلسة المحلية

      if (_selectedPaymentMethod == 'card' && !_hasSavedCard) {
         ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(content: Text('الرجاء ربط بطاقة فيزا أولاً ❌'), backgroundColor: AppTheme.dangerColor),
         );
         setState(() => _isPlacingOrder = false);
         return;
      }

      if (_selectedPaymentMethod == 'wallet') {
         if (_appUser == null || _appUser!.walletBalance < _finalAmount) {
             ScaffoldMessenger.of(context).showSnackBar(
               const SnackBar(content: Text('الرصيد في المحفظة غير كافٍ ❌'), backgroundColor: AppTheme.dangerColor),
             );
             setState(() => _isPlacingOrder = false);
             return;
         }
         
         // Deduct balance and add points
         final newBalance = _appUser!.walletBalance - _finalAmount;
         final earnedPoints = (_finalAmount / 10).floor(); // 1 point for every 10 ج.س
         final newPoints = _appUser!.loyaltyPoints + earnedPoints;
         
         await _dbHelper.updateWalletBalance(userId, newBalance);
         await _dbHelper.updateLoyaltyPoints(userId, newPoints);
         
         if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(content: Text('تم الدفع من المحفظة واكتساب $earnedPoints نقطة ولاء! ✨'), backgroundColor: AppTheme.successColor),
           );
         }
      }

      // Save order to database
      final orderId = await _dbHelper.saveOrder(
        userId: userId,
        restaurantId: 'res_1', // Default restaurant
        totalAmount: _finalAmount,
        status: 'preparing',
      );

      // Clear cart
      if (mounted) {
        Provider.of<CartProvider>(context, listen: false).clear();
      }

      setState(() => _isPlacingOrder = false);

      if (mounted) {
        // Navigate to order tracking
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => OrderTrackingScreen(orderId: orderId),
          ),
        );
      }
    } catch (e) {
      setState(() => _isPlacingOrder = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ أثناء تأكيد الطلب: $e'),
            backgroundColor: AppTheme.dangerColor,
          ),
        );
      }
    }
  }

  double get _finalAmount => widget.totalAmount + _deliveryFee - _discount + _tip;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('الدفع وإتمام الطلب'),
        centerTitle: true,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        children: [
          // Delivery Address
          _buildSectionTitle('عنوان التوصيل'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.location_on_rounded, color: AppTheme.primaryColor),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('المنزل - شارع التحرير', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text('شارع التحرير، القاهرة', style: TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
                    ],
                  ),
                ),
                TextButton(onPressed: () {}, child: const Text('تغيير')),
              ],
            ),
          ),

          const SizedBox(height: 24),
          // Payment Method
          _buildSectionTitle('طريقة الدفع'),
          Row(
            children: [
              _paymentMethodCard('card', Icons.credit_card_rounded, 'بطاقة ائتمان'),
              const SizedBox(width: 12),
              _paymentMethodCard('cash', Icons.money_rounded, 'كاش عند الاستلام'),
              const SizedBox(width: 12),
              _paymentMethodCard('wallet', Icons.account_balance_wallet_rounded, _appUser != null ? 'المحفظة\n(${_appUser!.walletBalance.toStringAsFixed(0)} ج)' : 'المحفظة'),
            ],
          ),

          if (_selectedPaymentMethod == 'card') ...[
            const SizedBox(height: 16),
            if (_hasSavedCard)
              _buildCreditCardMock()
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.dangerColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.dangerColor.withValues(alpha: 0.5)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.error_outline, color: AppTheme.dangerColor, size: 40),
                    const SizedBox(height: 10),
                    const Text('لا توجد بطاقة فيزا مرتبطة', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.dangerColor)),
                    const SizedBox(height: 5),
                    const Text('يجب ربط بطاقة فيزا للمتابعة بالدفع عبر البطاقة', style: TextStyle(color: AppTheme.dangerColor, fontSize: 12)),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () {
                        if (_appUser != null) {
                          Navigator.push(context, MaterialPageRoute(builder: (ctx) => WalletScreen(user: _appUser!))).then((_) => _loadUser());
                        }
                      },
                      icon: const Icon(Icons.add_card, color: Colors.white),
                      label: const Text('إضافة بطاقة الآن', style: TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.dangerColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
              ),
          ],

          const SizedBox(height: 24),
          // Promo Code
          _buildSectionTitle('كوبون الخصم'),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _promoController,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    hintText: 'مثال: MAHMOUD2026',
                    filled: true,
                    fillColor: Theme.of(context).cardColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                    prefixIcon: const Icon(Icons.local_offer_outlined),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _applyPromo,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                ),
                child: const Text('تطبيق', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ],
          ),

          const SizedBox(height: 24),
          // Delivery Tip
          _buildSectionTitle('إكرامية المندوب (اختياري)'),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _tipButton(0.0, 'بدون'),
              _tipButton(5.0, '+5'),
              _tipButton(10.0, '+10'),
              _tipButton(20.0, '+20'),
              _tipButton(50.0, '+50'),
            ],
          ),

          const SizedBox(height: 32),
          // Order Summary
          _buildSectionTitle('ملخص الطلب'),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Column(
              children: [
                _summaryRow('المجموع الفرعي', '${widget.totalAmount.toStringAsFixed(2)} ج.س'),
                const SizedBox(height: 10),
                _summaryRow('رسوم التوصيل', '+${_deliveryFee.toStringAsFixed(2)} ج.س'),
                if (_discount > 0) ...[
                  const SizedBox(height: 10),
                  _summaryRow('الخصم', '- ${_discount.toStringAsFixed(2)} ج.س', color: AppTheme.successColor),
                ],
                if (_tip > 0) ...[
                  const SizedBox(height: 10),
                  _summaryRow('الإكرامية', '+${_tip.toStringAsFixed(2)} ج.س', color: Colors.orange),
                ],
                const Divider(height: 24),
                _summaryRow('المجموع الإجمالي', '${_finalAmount.toStringAsFixed(2)} ج.س', isTotal: true),
              ],
            ),
          ),

          const SizedBox(height: 32),
          // Place Order Button
          ElevatedButton(
            onPressed: _isPlacingOrder ? null : _placeOrder,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 18),
              backgroundColor: AppTheme.successColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: _isPlacingOrder
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle_outline_rounded, color: Colors.white),
                      const SizedBox(width: 10),
                      Text(
                        'تأكيد الطلب - ${_finalAmount.toStringAsFixed(2)} ج.س',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    );
  }

  Widget _paymentMethodCard(String value, IconData icon, String label) {
    final isSelected = _selectedPaymentMethod == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedPaymentMethod = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryColor.withValues(alpha: 0.1) : Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? AppTheme.primaryColor : Theme.of(context).dividerColor,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? AppTheme.primaryColor : AppTheme.subTextColor, size: 28),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: isSelected ? AppTheme.primaryColor : AppTheme.subTextColor,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tipButton(double amount, String label) {
    final isSelected = _tip == amount;
    return GestureDetector(
      onTap: () => setState(() => _tip = amount),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.accentColor : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: isSelected ? AppTheme.accentColor : Theme.of(context).dividerColor),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.subTextColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {Color? color, bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 18 : 15,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            color: isTotal ? Theme.of(context).textTheme.bodyLarge!.color : AppTheme.subTextColor,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isTotal ? 20 : 15,
            fontWeight: FontWeight.bold,
            color: color ?? (isTotal ? AppTheme.primaryColor : Theme.of(context).textTheme.bodyLarge!.color),
          ),
        ),
      ],
    );
  }

  Widget _buildCreditCardMock() {
    final String cardNumber = _savedCard != null ? (_savedCard!['card_number_masked'] ?? '**** **** **** ****') : '**** **** **** 1234';
    final String cardHolder = _savedCard != null ? (_savedCard!['card_holder'] ?? '').toUpperCase() : 'MAHMOUD USER';
    final String expiry = _savedCard != null ? '${_savedCard!['expiry_month']}/${_savedCard!['expiry_year']}' : '12/28';

    return Container(
      height: 190,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E1E1E), Color(0xFF3A3A3A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Image.network(
                'https://upload.wikimedia.org/wikipedia/commons/thumb/2/2a/Mastercard-logo.svg/1280px-Mastercard-logo.svg.png',
                height: 36,
                errorBuilder: (_, __, ___) => const Icon(Icons.credit_card, color: Colors.white, size: 36),
              ),
              const Icon(Icons.wifi, color: Colors.white70, size: 28),
            ],
          ),
          Text(
            cardNumber,
            style: const TextStyle(color: Colors.white, fontSize: 20, letterSpacing: 2, fontFamily: 'monospace'),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('CARDHOLDER', style: TextStyle(color: Colors.white54, fontSize: 10)),
                  Text(cardHolder, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('EXPIRES', style: TextStyle(color: Colors.white54, fontSize: 10)),
                  Text(expiry, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

