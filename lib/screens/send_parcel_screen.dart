import 'package:flutter/material.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/l10n/app_localizations.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';

class SendParcelScreen extends StatefulWidget {
  const SendParcelScreen({super.key});

  @override
  State<SendParcelScreen> createState() => _SendParcelScreenState();
}

class _SendParcelScreenState extends State<SendParcelScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pickupCtrl = TextEditingController();
  final _deliveryCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final DatabaseHelper _db = DatabaseHelper();
  bool _isLoading = false;
  double _estimatedPrice = 15.0;

  @override
  void dispose() {
    _pickupCtrl.dispose();
    _deliveryCtrl.dispose();
    _descCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  void _updatePrice() {
    final w = double.tryParse(_weightCtrl.text) ?? 0;
    setState(() {
      // Base price 15 + 5 per kg
      _estimatedPrice = 15 + (w * 5);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      // Get current user
      final profile = await _db.getUserProfile();
      final userId = profile?['uid'] as String? ?? 'cust_1';
      final weight = double.tryParse(_weightCtrl.text) ?? 0.5;

      // Save parcel to database
      final parcelId = await _db.saveParcel(
        userId: userId,
        pickupAddress: _pickupCtrl.text.trim(),
        deliveryAddress: _deliveryCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        weight: weight,
        price: _estimatedPrice,
      );

      if (mounted) {
        setState(() => _isLoading = false);
        // Show success dialog
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(gradient: AppTheme.successGradient(), shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, color: Colors.white, size: 36),
              ),
              const SizedBox(height: 16),
              const Text('تم إرسال الطلب!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('رقم الطرد:\n$parcelId', textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.subTextColor, fontSize: 13)),
              const SizedBox(height: 6),
              Text('السعر: ${_estimatedPrice.toStringAsFixed(0)} ج.س',
                  style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              const Text('سيتم التواصل معك لتأكيد موعد الاستلام خلال 15 دقيقة.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
            ]),
            actions: [
              ElevatedButton(
                onPressed: () { Navigator.pop(ctx); Navigator.pop(context); },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  minimumSize: const Size(double.infinity, 44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('حسناً', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: AppTheme.dangerColor),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(loc?.parcelDelivery ?? 'توصيل الطرود'),
        centerTitle: true,
        backgroundColor: Theme.of(context).cardColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info banner
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient(),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(children: [
                  Icon(Icons.local_shipping_rounded, color: Colors.white, size: 28),
                  SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('خدمة توصيل الطرود', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('توصيل سريع داخل الخرطوم خلال 2-4 ساعات', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ])),
                ]),
              ),

              _label('📍 موقع الاستلام'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _pickupCtrl,
                decoration: _inputDecor('اسم الحي أو الشارع، مثال: الرياض - شارع 15', Icons.location_on_rounded),
                validator: (v) => (v?.isEmpty ?? true) ? 'موقع الاستلام مطلوب' : null,
              ),
              const SizedBox(height: 18),

              _label('🏠 موقع التسليم'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _deliveryCtrl,
                decoration: _inputDecor('عنوان التسليم بالتفصيل', Icons.location_on_outlined),
                validator: (v) => (v?.isEmpty ?? true) ? 'موقع التسليم مطلوب' : null,
              ),
              const SizedBox(height: 18),

              _label('📦 وصف الطرد'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: _inputDecor('مثال: ملابس، مستندات، أجهزة...', Icons.inventory_2_outlined),
                validator: (v) => (v?.isEmpty ?? true) ? 'وصف الطرد مطلوب' : null,
              ),
              const SizedBox(height: 18),

              _label('⚖️ وزن الطرد (كجم)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _weightCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => _updatePrice(),
                decoration: _inputDecor('مثال: 2.5', Icons.scale_outlined).copyWith(suffixText: 'كجم'),
                validator: (v) {
                  if (v?.isEmpty ?? true) return 'وزن الطرد مطلوب';
                  if (double.tryParse(v!) == null) return 'أدخل رقماً صحيحاً';
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Price estimate
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
                ),
                child: Column(children: [
                  const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('السعر الأساسي:', style: TextStyle(color: AppTheme.subTextColor, fontSize: 13)),
                    Text('15 ج.س', style: TextStyle(fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 6),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('سعر الوزن:', style: TextStyle(color: AppTheme.subTextColor, fontSize: 13)),
                    Text('${((double.tryParse(_weightCtrl.text) ?? 0) * 5).toStringAsFixed(0)} ج.س', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ]),
                  const Divider(height: 16),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('السعر الإجمالي:', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    Text('${_estimatedPrice.toStringAsFixed(0)} ج.س',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                  ]),
                ]),
              ),
              const SizedBox(height: 28),

              // Submit
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                      : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.send_rounded, color: Colors.white),
                          SizedBox(width: 8),
                          Text('إرسال الطرد', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                        ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold));

  InputDecoration _inputDecor(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 13),
    prefixIcon: Icon(icon, size: 20),
    filled: true,
    fillColor: Theme.of(context).cardColor,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Theme.of(context).dividerColor)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Theme.of(context).dividerColor)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
  );
}
