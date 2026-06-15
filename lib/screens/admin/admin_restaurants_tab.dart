import 'package:flutter/material.dart';
import 'dart:io';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/utils/smart_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

// ── نوع المتجر ───────────────────────────────────────────────────
const List<String> kStoreTypes = [
  'مطعم', 'بقالة', 'صيدلية', 'حلويات', 'مشويات',
  'مشروبات', 'مخبوزات', 'خضروات وفواكه', 'عام',
];

class AdminRestaurantsTab extends StatefulWidget {
  final List<Restaurant> restaurants;
  final DatabaseHelper dbHelper;
  final VoidCallback onRefresh;
  final void Function(String msg, {bool isError}) showSnack;

  const AdminRestaurantsTab({
    super.key,
    required this.restaurants,
    required this.dbHelper,
    required this.onRefresh,
    required this.showSnack,
  });

  @override
  State<AdminRestaurantsTab> createState() => _AdminRestaurantsTabState();
}

class _AdminRestaurantsTabState extends State<AdminRestaurantsTab> {
  // key per store — incrementing forces FutureBuilder to refetch
  final Map<String, int> _productRefreshKeys = {};

  int _keyFor(String storeId) => _productRefreshKeys[storeId] ?? 0;

  void _refreshProducts(String storeId) {
    setState(() => _productRefreshKeys[storeId] = _keyFor(storeId) + 1);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      widget.restaurants.isEmpty
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              ShaderMask(shaderCallback: (b) => AppTheme.primaryGradient().createShader(b),
                  child: const Icon(Icons.store_rounded, size: 64, color: Colors.white)),
              const SizedBox(height: 16),
              const Text('لا توجد متاجر في النظام', style: TextStyle(color: AppTheme.subTextColor, fontSize: 15)),
            ]))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              physics: const BouncingScrollPhysics(),
              itemCount: widget.restaurants.length,
              itemBuilder: (ctx, i) => _storeCard(ctx, widget.restaurants[i]),
            ),
      Positioned(
        bottom: 24, left: 16, right: 16,
        child: GestureDetector(
          onTap: () => _showAddStoreDialog(context),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient(),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.4), blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.add_business_rounded, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text('إضافة متجر / مطعم جديد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
            ]),
          ),
        ),
      ),
    ]);
  }

  Widget _storeCard(BuildContext context, Restaurant res) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: res.imageUrl.startsWith('http')
              ? Image.network(res.imageUrl, width: 50, height: 50, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _placeholder())
              : _placeholder(),
        ),
        title: Text(res.name,
            style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 15)),
        subtitle: Row(children: [
          _tag(res.category, Icons.category_rounded, AppTheme.primaryColor),
          const SizedBox(width: 8),
          _tag(res.rating, Icons.star_rounded, Colors.amber),
        ]),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          GestureDetector(
            onTap: () => _confirmDelete(context, res),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: AppTheme.dangerColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.delete_outline_rounded, color: AppTheme.dangerColor, size: 18),
            ),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.expand_more_rounded, color: AppTheme.subTextColor),
        ]),
        children: [_productsSection(context, res)],
      ),
    );
  }

  Widget _productsSection(BuildContext context, Restaurant res) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
      ),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(children: [
            Text('المنتجات',
                style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold)),
            const Spacer(),
            GestureDetector(
              onTap: () => _showAddProductDialog(context, res.id),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(20)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.add_rounded, color: Colors.white, size: 14),
                  SizedBox(width: 4),
                  Text('+ إضافة منتج', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ]),
              ),
            ),
          ]),
        ),
        // FutureBuilder يُعاد بناؤه عند تغيير المفتاح
        FutureBuilder<List<Product>>(
          key: ValueKey('${res.id}_${_keyFor(res.id)}'),
          future: widget.dbHelper.getProducts(res.id),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Padding(padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor));
            }
            if (!snap.hasData || snap.data!.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  Icon(Icons.fastfood_outlined, size: 36, color: Colors.grey.withValues(alpha: 0.4)),
                  const SizedBox(height: 8),
                  const Text('لا توجد منتجات — اضغط + لإضافة أول منتج',
                      style: TextStyle(color: AppTheme.subTextColor, fontSize: 12), textAlign: TextAlign.center),
                ]),
              );
            }
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: snap.data!.length,
              separatorBuilder: (_, __) => Divider(color: Theme.of(context).dividerColor, height: 0),
              itemBuilder: (ctx, i) => _productTile(ctx, snap.data![i], res.id),
            );
          },
        ),
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _productTile(BuildContext context, Product product, String storeId) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(width: 54, height: 54,
            child: Image(image: getSmartImageProvider(product.imageUrl), fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(color: Theme.of(context).cardColor,
                  child: const Icon(Icons.fastfood_rounded, color: Colors.grey, size: 24)))),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(product.name,
              style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 13, fontWeight: FontWeight.w600),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          if (product.description.isNotEmpty)
            Text(product.description, style: const TextStyle(color: Colors.grey, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
          Text('${product.price.toStringAsFixed(0)} ج.س',
              style: const TextStyle(color: AppTheme.successColor, fontSize: 13, fontWeight: FontWeight.bold)),
        ])),
        _iconBtn(Icons.edit_rounded, AppTheme.accentColor, () => _showEditProductDialog(context, product, storeId)),
        const SizedBox(width: 6),
        _iconBtn(Icons.delete_rounded, AppTheme.dangerColor, () => _confirmDeleteProduct(context, product, storeId)),
      ]),
    );
  }

  // ── إضافة متجر ───────────────────────────────────────────────
  void _showAddStoreDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final ratingCtrl = TextEditingController(text: '4.5');
    final deliveryTimeCtrl = TextEditingController(text: '20-30 دقيقة');
    final deliveryFeeCtrl = TextEditingController(text: '15 ج.س');
    final imageCtrl = TextEditingController();
    String selectedType = kStoreTypes.first;

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(builder: (ctx, setS) {
        return _sheet(context, title: 'إضافة متجر / مطعم', icon: Icons.add_business_rounded,
          children: [
            _field(context, nameCtrl, 'اسم المتجر *', Icons.store_rounded),
            const SizedBox(height: 12),
            // نوع المتجر dropdown
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedType,
                  isExpanded: true,
                  dropdownColor: Theme.of(context).cardColor,
                  items: kStoreTypes.map((t) => DropdownMenuItem(value: t,
                      child: Row(children: [
                        const Icon(Icons.category_rounded, size: 16, color: AppTheme.primaryColor),
                        const SizedBox(width: 8),
                        Text(t),
                      ]))).toList(),
                  onChanged: (v) => setS(() => selectedType = v ?? selectedType),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _field(context, ratingCtrl, 'التقييم', Icons.star_rounded, keyboard: TextInputType.number),
            const SizedBox(height: 12),
            _field(context, deliveryTimeCtrl, 'وقت التوصيل', Icons.timer_rounded),
            const SizedBox(height: 12),
            _field(context, deliveryFeeCtrl, 'رسوم التوصيل', Icons.payments_rounded),
            const SizedBox(height: 12),
            _imageRow(context, imageCtrl, setS),
          ],
          confirmLabel: 'إضافة المتجر',
          onConfirm: () async {
            if (nameCtrl.text.isEmpty) { widget.showSnack('يرجى إدخال الاسم', isError: true); return; }
            final res = Restaurant(
              id: 'store_${DateTime.now().millisecondsSinceEpoch}',
              name: nameCtrl.text.trim(),
              category: selectedType,
              rating: ratingCtrl.text.isEmpty ? '4.0' : ratingCtrl.text,
              deliveryTime: deliveryTimeCtrl.text.isEmpty ? '30 دقيقة' : deliveryTimeCtrl.text,
              deliveryFee: deliveryFeeCtrl.text.isEmpty ? '15 ج.س' : deliveryFeeCtrl.text,
              imageUrl: imageCtrl.text.isEmpty
                  ? 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=500&h=300&fit=crop&q=80'
                  : imageCtrl.text,
            );
            await widget.dbHelper.addRestaurant(res);
            if (context.mounted) Navigator.pop(context);
            widget.onRefresh();
            widget.showSnack('✅ تمت إضافة "${res.name}" بنجاح');
          },
        );
      }),
    );
  }

  // ── إضافة منتج ───────────────────────────────────────────────
  void _showAddProductDialog(BuildContext context, String storeId) {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final imageCtrl = TextEditingController();
    _openProductSheet(context,
      title: 'إضافة منتج جديد', icon: Icons.add_shopping_cart_rounded,
      nameCtrl: nameCtrl, priceCtrl: priceCtrl, descCtrl: descCtrl, imageCtrl: imageCtrl,
      confirmLabel: 'إضافة المنتج',
      onConfirm: () async {
        if (nameCtrl.text.isEmpty) { widget.showSnack('يرجى إدخال اسم المنتج', isError: true); return; }
        final product = Product(
          id: 'prod_${DateTime.now().millisecondsSinceEpoch}',
          restaurantId: storeId,
          name: nameCtrl.text.trim(),
          description: descCtrl.text.trim(),
          price: double.tryParse(priceCtrl.text) ?? 0.0,
          imageUrl: imageCtrl.text.isNotEmpty
              ? imageCtrl.text
              : 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=300&h=300&fit=crop&q=80',
        );
        await widget.dbHelper.addProduct(product);
        if (context.mounted) Navigator.pop(context);
        // تحديث قائمة المنتجات محلياً فقط — بدون إعادة تحميل كل شيء
        _refreshProducts(storeId);
        widget.showSnack('✅ تمت إضافة "${product.name}"');
      },
    );
  }

  // ── تعديل منتج ───────────────────────────────────────────────
  void _showEditProductDialog(BuildContext context, Product product, String storeId) {
    final nameCtrl = TextEditingController(text: product.name);
    final priceCtrl = TextEditingController(text: product.price.toString());
    final descCtrl = TextEditingController(text: product.description);
    final imageCtrl = TextEditingController(text: product.imageUrl);
    _openProductSheet(context,
      title: 'تعديل المنتج', icon: Icons.edit_rounded,
      nameCtrl: nameCtrl, priceCtrl: priceCtrl, descCtrl: descCtrl, imageCtrl: imageCtrl,
      confirmLabel: 'حفظ التعديلات',
      onConfirm: () async {
        final updated = Product(
          id: product.id, restaurantId: product.restaurantId,
          name: nameCtrl.text.trim(), description: descCtrl.text.trim(),
          price: double.tryParse(priceCtrl.text) ?? product.price,
          imageUrl: imageCtrl.text.isNotEmpty ? imageCtrl.text : product.imageUrl,
        );
        await widget.dbHelper.updateProduct(updated);
        if (context.mounted) Navigator.pop(context);
        _refreshProducts(storeId);
        widget.showSnack('✅ تم تعديل "${updated.name}"');
      },
    );
  }

  void _confirmDelete(BuildContext context, Restaurant res) {
    showDialog(context: context, builder: (_) => _dialog(context,
      icon: Icons.store_mall_directory_rounded, iconColor: AppTheme.dangerColor,
      title: 'حذف المتجر',
      content: 'سيُحذف "${res.name}" وجميع منتجاته. هل تتابع؟',
      confirmLabel: 'حذف', confirmColor: AppTheme.dangerColor,
      onConfirm: () async {
        await widget.dbHelper.deleteRestaurant(res.id);
        widget.onRefresh();
        widget.showSnack('تم حذف "${res.name}"');
      },
    ));
  }

  void _confirmDeleteProduct(BuildContext context, Product product, String storeId) {
    showDialog(context: context, builder: (_) => _dialog(context,
      icon: Icons.fastfood_rounded, iconColor: AppTheme.dangerColor,
      title: 'حذف المنتج',
      content: 'هل تريد حذف "${product.name}"؟',
      confirmLabel: 'حذف', confirmColor: AppTheme.dangerColor,
      onConfirm: () async {
        await widget.dbHelper.deleteProduct(product.id);
        _refreshProducts(storeId);
        widget.showSnack('تم حذف "${product.name}"');
      },
    ));
  }

  // ── Product sheet ─────────────────────────────────────────────
  void _openProductSheet(BuildContext context, {
    required String title, required IconData icon,
    required TextEditingController nameCtrl, required TextEditingController priceCtrl,
    required TextEditingController descCtrl, required TextEditingController imageCtrl,
    required String confirmLabel, required VoidCallback onConfirm,
  }) {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(builder: (ctx, setS) {
        return _sheet(context, title: title, icon: icon, confirmLabel: confirmLabel, onConfirm: onConfirm,
          children: [
            if (imageCtrl.text.isNotEmpty)
              Container(height: 130, margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: Theme.of(context).dividerColor)),
                child: ClipRRect(borderRadius: BorderRadius.circular(14),
                  child: Image.network(imageCtrl.text, fit: BoxFit.cover, width: double.infinity,
                    errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_rounded, color: Colors.grey)))),
            _field(context, nameCtrl, 'اسم المنتج *', Icons.label_rounded),
            const SizedBox(height: 12),
            _field(context, priceCtrl, 'السعر (ج.س) *', Icons.monetization_on_rounded, keyboard: TextInputType.number),
            const SizedBox(height: 12),
            _field(context, descCtrl, 'الوصف', Icons.description_rounded),
            const SizedBox(height: 12),
            _imageRow(context, imageCtrl, setS),
          ],
        );
      }),
    );
  }

  // ── Shared sheet ──────────────────────────────────────────────
  Widget _sheet(BuildContext context, {
    required String title, required IconData icon,
    required List<Widget> children, required String confirmLabel, required VoidCallback onConfirm,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
        child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Theme.of(context).dividerColor, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 18),
          Row(children: [
            ShaderMask(shaderCallback: (b) => AppTheme.primaryGradient().createShader(b), child: Icon(icon, color: Colors.white, size: 22)),
            const SizedBox(width: 10),
            Text(title, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 17, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 18),
          ...children,
          const SizedBox(height: 16),
          GestureDetector(
            onTap: onConfirm,
            child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 5))]),
              child: Center(child: Text(confirmLabel, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)))),
          ),
          const SizedBox(height: 8),
        ])),
      ),
    );
  }

  Widget _imageRow(BuildContext context, TextEditingController ctrl, StateSetter setS) {
    return Row(children: [
      Expanded(child: TextField(controller: ctrl, onChanged: (_) => setS(() {}),
        style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!),
        decoration: _decor(context, 'رابط الصورة أو اختر من المعرض', Icons.image_rounded))),
      const SizedBox(width: 8),
      GestureDetector(
        onTap: () async {
          final f = await ImagePicker().pickImage(source: ImageSource.gallery);
          if (f != null) {
            final dir = await getApplicationDocumentsDirectory();
            final path = '${dir.path}/${DateTime.now().millisecondsSinceEpoch}.png';
            await File(f.path).copy(path);
            setS(() => ctrl.text = path);
          }
        },
        child: Container(width: 52, height: 52,
          decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.photo_library_rounded, color: Colors.white, size: 22)),
      ),
    ]);
  }

  // ── Helpers ───────────────────────────────────────────────────
  Widget _field(BuildContext context, TextEditingController ctrl, String label, IconData icon,
      {TextInputType keyboard = TextInputType.text}) {
    return TextField(controller: ctrl, keyboardType: keyboard,
      style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!),
      decoration: _decor(context, label, icon));
  }

  InputDecoration _decor(BuildContext context, String label, IconData icon) => InputDecoration(
    labelText: label, labelStyle: const TextStyle(color: AppTheme.subTextColor, fontSize: 13),
    prefixIcon: Icon(icon, color: AppTheme.primaryColor, size: 18),
    filled: true, fillColor: Theme.of(context).scaffoldBackgroundColor,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Theme.of(context).dividerColor)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Theme.of(context).dividerColor)),
    focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: AppTheme.primaryColor, width: 2)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
  );

  Widget _tag(String label, IconData icon, Color color) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 11, color: color), const SizedBox(width: 3),
    Text(label, style: TextStyle(color: color, fontSize: 11)),
  ]);

  Widget _placeholder() => Container(width: 50, height: 50,
      color: AppTheme.primaryColor.withValues(alpha: 0.15),
      child: const Icon(Icons.store_rounded, color: AppTheme.primaryColor));

  Widget _iconBtn(IconData icon, Color color, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
      child: Icon(icon, color: color, size: 16)));

  Widget _dialog(BuildContext context, {required IconData icon, required Color iconColor,
      required String title, required String content, required String confirmLabel,
      required Color confirmColor, required VoidCallback onConfirm}) {
    return Dialog(
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Theme.of(context).dividerColor)),
      child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: iconColor.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 30)),
        const SizedBox(height: 14),
        Text(title, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(content, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 13)),
        const SizedBox(height: 22),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text('إلغاء'))),
          const SizedBox(width: 12),
          Expanded(child: ElevatedButton(
            onPressed: () { Navigator.pop(context); onConfirm(); },
            style: ElevatedButton.styleFrom(backgroundColor: confirmColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text(confirmLabel, style: const TextStyle(color: Colors.white)))),
        ]),
      ])),
    );
  }
}
