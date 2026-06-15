import 'package:flutter/material.dart';
import 'dart:async';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/l10n/app_localizations.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/screens/categories_screen.dart';
import 'package:mahmoud_delivery/screens/store_listing_screen.dart';
import 'package:mahmoud_delivery/screens/grocery_products_screen.dart';
import 'package:mahmoud_delivery/screens/pharmacy_products_screen.dart';
import 'package:mahmoud_delivery/screens/send_parcel_screen.dart';
import 'package:mahmoud_delivery/screens/orders_history_screen.dart';
import 'package:mahmoud_delivery/screens/profile_screen.dart';
import 'package:mahmoud_delivery/screens/notifications_screen.dart';
import 'package:mahmoud_delivery/screens/offers_screen.dart';
import 'package:mahmoud_delivery/screens/cart_screen.dart';
import 'package:mahmoud_delivery/services/cart_provider.dart';
import 'package:mahmoud_delivery/screens/smart_recommendations_screen.dart';
import 'package:mahmoud_delivery/screens/ai_chatbot_screen.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Mock userId — replace with real auth session userId
  static const String _userId = 'user_001';

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset('assets/images/logo.png', height: 36, width: 36, fit: BoxFit.contain),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.location_on_rounded, size: 13, color: AppTheme.primaryColor),
                    const SizedBox(width: 3),
                    Text(loc?.deliverTo ?? 'توصيل إلى', style: const TextStyle(fontSize: 10, color: AppTheme.subTextColor)),
                  ]),
                  Text(loc?.homeAddress ?? 'المنزل - شارع التحرير',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Consumer<CartProvider>(
            builder: (context, cart, child) => Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: Theme.of(context).dividerColor)),
                  child: IconButton(
                    icon: const Icon(Icons.shopping_bag_outlined, size: 22),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())),
                  ),
                ),
                if (cart.itemCount > 0)
                  Positioned(right: 4, top: 4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppTheme.primaryColor, AppTheme.secondaryColor]), shape: BoxShape.circle),
                      child: Text('${cart.itemCount}', style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold)),
                    )),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: Theme.of(context).dividerColor)),
            child: Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined, size: 22),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                ),
                Positioned(right: 8, top: 8,
                  child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.dangerColor, shape: BoxShape.circle))),
              ],
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Greeting ──────────────────────────────────────
              Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('مرحباً بك 👋', style: TextStyle(fontSize: 13, color: Theme.of(context).textTheme.bodyMedium?.color)),
                  const Text('ماذا تريد اليوم؟', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                ])),
              ]),
              const SizedBox(height: 14),
              // ── Search Bar ────────────────────────────────────
              TextField(
                onSubmitted: (value) {
                  if (value.isNotEmpty) Navigator.push(context, MaterialPageRoute(builder: (_) => const StoreListingScreen()));
                },
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: loc?.searchPlaceholder ?? 'ابحث عن مطعم أو وجبة...',
                  prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.primaryColor),
                  suffixIcon: Container(
                    margin: const EdgeInsets.all(6),
                    decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.tune_rounded, color: Colors.white, size: 18),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const _PromotionsCarousel(),
              const SizedBox(height: 24),
              // Categories Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    loc?.categoriesSection ?? (loc?.categories ?? 'التصنيفات'),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const CategoriesScreen()),
                      );
                    },
                    child: Text(loc?.viewAll ?? 'عرض الكل'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 110,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _buildCategoryCard(context, 'مطاعم', 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=300&h=300&fit=crop&q=80', Colors.orange, const StoreListingScreen()),
                    _buildCategoryCard(context, 'بقالة', 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=300&h=300&fit=crop&q=80', Colors.green, const GroceryProductsScreen()),
                    _buildCategoryCard(context, 'صيدلية', 'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?w=300&h=300&fit=crop&q=80', Colors.red, const PharmacyProductsScreen()),
                    _buildCategoryCard(context, 'حلويات', 'https://images.unsplash.com/photo-1551024601-bec78aea704b?w=300&h=300&fit=crop&q=80', Colors.pink, const StoreListingScreen(filterCategory: 'حلويات')),
                    _buildCategoryCard(context, 'طرود', 'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?w=300&h=300&fit=crop&q=80', Colors.purple, const SendParcelScreen()),
                    _buildCategoryCard(context, 'مشويات', 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=300&h=300&fit=crop&q=80', Colors.deepOrange, const StoreListingScreen(filterCategory: 'مشويات')),
                    _buildCategoryCard(context, 'مشروبات', 'https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=300&h=300&fit=crop&q=80', Colors.blue, const StoreListingScreen(filterCategory: 'مشروبات')),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Popular Stores
              Text(
                loc?.mostPopular ?? (loc?.mostOrdered ?? 'الأكثر طلباً'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _buildStoreCard(context, 'مطعم البركة', 'وجبات سريعة', '4.5', '20-30 دقيقة', '15 جنيه',
                'https://images.unsplash.com/photo-1550547660-d9450f859349?auto=format&fit=crop&w=500&q=60'),
              _buildStoreCard(context, 'سوبر ماركت الخير', 'بقالة', '4.8', '15-25 دقيقة', '10 جنيه',
                'https://images.unsplash.com/photo-1542838132-92c53300491e?auto=format&fit=crop&w=500&q=60'),
              _buildStoreCard(context, 'مطعم الشاورما', 'مأكولات عربية', '4.7', '25-35 دقيقة', '12 جنيه',
                'https://images.unsplash.com/photo-1529193591184-b1d58069ecdd?auto=format&fit=crop&w=500&q=60'),
              const SizedBox(height: 24),
              // Featured Products
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('🍔 الوجبات المميزة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StoreListingScreen())), child: Text(loc?.viewAll ?? 'عرض الكل')),
              ]),
              const SizedBox(height: 12),
              SizedBox(
                height: 220,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _buildProductCard(context, 'برجر كلاسيك', 'مطعم البركة', '45', 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=500&q=60', Colors.orange),
                    _buildProductCard(context, 'بيتزا مارغريتا', 'مطعم إيطالي', '75', 'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=500&q=60', Colors.red),
                    _buildProductCard(context, 'شاورما عربي', 'مطعم الشاورما', '35', 'https://images.unsplash.com/photo-1529144415895-6aaf8be872fb?auto=format&fit=crop&w=500&q=60', Colors.brown),
                    _buildProductCard(context, 'فطار مصري', 'مطعم الصباح', '25', 'https://images.unsplash.com/photo-1525351484163-7529414344d8?auto=format&fit=crop&w=500&q=60', Colors.amber),
                    _buildProductCard(context, 'مشويات مشكلة', 'مطعم المشويات', '120', 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=500&q=60', Colors.deepOrange),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // ─── NEW SECTION: Healthy & Fresh ───────────────────────────
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF11998E), Color(0xFF38EF7D)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Row(children: [
                    Text('🌿 ', style: TextStyle(fontSize: 22)),
                    Text('صحي وطازج', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                    Spacer(),
                    Text('الأفضل لصحتك', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ]),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 150,
                    child: ListView(scrollDirection: Axis.horizontal, children: [
                      _buildHealthyCard('سلطة سيزر', '25 ج.س', 'https://images.unsplash.com/photo-1550304943-4f24f54ddde9?auto=format&fit=crop&w=300&q=60'),
                      _buildHealthyCard('أفوكادو توست', '30 ج.س', 'https://images.unsplash.com/photo-1603046891744-76e6300f82ef?auto=format&fit=crop&w=300&q=60'),
                      _buildHealthyCard('عصير برتقال', '15 ج.س', 'https://images.unsplash.com/photo-1621263764928-df1444c5e859?auto=format&fit=crop&w=300&q=60'),
                      _buildHealthyCard('بوكيه الفواكه', '40 ج.س', 'https://images.unsplash.com/photo-1490474418585-ba9bad8fd0ea?auto=format&fit=crop&w=300&q=60'),
                      _buildHealthyCard('يوغرت بالعسل', '20 ج.س', 'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=300&q=60'),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 24),
              // Sweets Section
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('🍰 الحلويات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StoreListingScreen(filterCategory: 'حلويات'))), child: Text(loc?.viewAll ?? 'عرض الكل')),
              ]),
              const SizedBox(height: 12),
              SizedBox(
                height: 220,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  _buildProductCard(context, 'كنافة نابلسية', 'حلويات الشرق', '30', 'https://images.unsplash.com/photo-1551024601-bec78aea704b?auto=format&fit=crop&w=500&q=60', Colors.pink),
                  _buildProductCard(context, 'بسبوسة', 'حلويات الصباح', '20', 'https://images.unsplash.com/photo-1579372786545-d24232daf58c?auto=format&fit=crop&w=500&q=60', Colors.amber),
                  _buildProductCard(context, 'جاتو شوكولاتة', 'كافيه الحلو', '50', 'https://images.unsplash.com/photo-1578985545062-69928b1d9587?auto=format&fit=crop&w=500&q=60', Colors.brown),
                  _buildProductCard(context, 'مولن كيك', 'كافيه باريس', '40', 'https://images.unsplash.com/photo-1606313564200-e75d5e30476c?auto=format&fit=crop&w=500&q=60', Colors.purple),
                  _buildProductCard(context, 'آيس كريم', 'آيس باركو', '18', 'https://images.unsplash.com/photo-1563805042-7684c019e1cb?auto=format&fit=crop&w=500&q=60', Colors.cyan),
                ]),
              ),
              const SizedBox(height: 24),
              // Pharmacy Section
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('💊 منتجات الصيدلية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PharmacyProductsScreen())), child: Text(loc?.viewAll ?? 'عرض الكل')),
              ]),
              const SizedBox(height: 12),
              SizedBox(
                height: 220,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  _buildProductCard(context, 'فيتامين C', 'صيدلية الشفاء', '45', 'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?auto=format&fit=crop&w=500&q=60', Colors.orange),
                  _buildProductCard(context, 'مسكن ألم', 'صيدلية النور', '12', 'https://images.unsplash.com/photo-1585435557343-3b092031a831?auto=format&fit=crop&w=500&q=60', Colors.red),
                  _buildProductCard(context, 'كمامة طبية', 'الصيدلية المركزية', '8', 'https://images.unsplash.com/photo-1609743522653-52354461eb27?auto=format&fit=crop&w=500&q=60', Colors.blue),
                  _buildProductCard(context, 'معقم يدين', 'صيدلية الحياة', '15', 'https://images.unsplash.com/photo-1584362917165-526a968579e8?auto=format&fit=crop&w=500&q=60', Colors.teal),
                  _buildProductCard(context, 'شامبو طبي', 'صيدلية الشفاء', '55', 'https://images.unsplash.com/photo-1585282263861-f55e341878f8?auto=format&fit=crop&w=500&q=60', Colors.indigo),
                ]),
              ),
              const SizedBox(height: 24),
              // Drinks Section
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('🥤 المشروبات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StoreListingScreen(filterCategory: 'مشروبات'))), child: Text(loc?.viewAll ?? 'عرض الكل')),
              ]),
              const SizedBox(height: 12),
              SizedBox(
                height: 220,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  _buildProductCard(context, 'عصير برتقال', 'متجر العصائر', '15', 'https://images.unsplash.com/photo-1621263764928-df1444c5e859?auto=format&fit=crop&w=500&q=60', Colors.orange),
                  _buildProductCard(context, 'موكا فرابيه', 'كافيه كودو', '35', 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?auto=format&fit=crop&w=500&q=60', Colors.brown),
                  _buildProductCard(context, 'لاتيه بارد', 'ستاربكس', '40', 'https://images.unsplash.com/photo-1461023058943-07fcbe16d735?auto=format&fit=crop&w=500&q=60', Colors.amber),
                  _buildProductCard(context, 'ليموناضة', 'عصائر الطازج', '20', 'https://images.unsplash.com/photo-1513558161293-cdaf765ed2fd?auto=format&fit=crop&w=500&q=60', Colors.yellow),
                  _buildProductCard(context, 'سموزي فواكه', 'بار العصائر', '30', 'https://images.unsplash.com/photo-1505252585461-04db1eb84625?auto=format&fit=crop&w=500&q=60', Colors.pink),
                ]),
              ),
              const SizedBox(height: 16),
              // ─── AI Smart Recommendations ─────────────────────────────
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Row(children: [
                  Icon(Icons.auto_awesome_rounded, color: AppTheme.primaryColor, size: 18),
                  SizedBox(width: 6),
                  Text('✨ توصيات ذكية لك', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ]),
                TextButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SmartRecommendationsScreen(userId: _userId))),
                  child: const Text('عرض الكل'),
                ),
              ]),
              const SizedBox(height: 4),
              Text('بناءً على طلباتك السابقة والوقت الحالي', style: TextStyle(color: Colors.grey[500], fontSize: 12)),
              const SizedBox(height: 12),
              SizedBox(
                height: 50,
                child: InkWell(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SmartRecommendationsScreen(userId: _userId))),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient(),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
                      SizedBox(width: 8),
                      Text('اكتشف توصياتك الشخصية الآن', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      Spacer(),
                      Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 14),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      // AI Chatbot FAB
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AIChatbotScreen(userId: _userId))),
        backgroundColor: AppTheme.primaryColor,
        elevation: 8,
        icon: const Icon(Icons.smart_toy_rounded, color: Colors.white),
        label: const Text('مساعد ذكي', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: _buildBottomNav(context, loc),
    );
  }

  Widget _buildBottomNav(BuildContext context, dynamic loc) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).bottomNavigationBarTheme.backgroundColor ?? Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(context, Icons.home_rounded, Icons.home_outlined, loc?.home ?? 'الرئيسية', true, null),
              _navItem(context, Icons.grid_view_rounded, Icons.grid_view_outlined, loc?.categories ?? 'التصنيفات', false, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CategoriesScreen()))),
              _navItem(context, Icons.receipt_long_rounded, Icons.receipt_long_outlined, loc?.myOrders ?? 'طلباتي', false, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersHistoryScreen()))),
              _navItem(context, Icons.local_offer_rounded, Icons.local_offer_outlined, loc?.offers ?? 'العروض', false, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OffersScreen()))),
              _navItem(context, Icons.person_rounded, Icons.person_outlined, loc?.profile ?? 'حسابي', false, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(BuildContext context, IconData activeIcon, IconData inactiveIcon, String label, bool isActive, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: isActive ? 16 : 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppTheme.primaryColor.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ShaderMask(
            shaderCallback: (b) => (isActive ? AppTheme.primaryGradient() : const LinearGradient(colors: [AppTheme.subTextColor, AppTheme.subTextColor])).createShader(b),
            child: Icon(isActive ? activeIcon : inactiveIcon, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 10, fontWeight: isActive ? FontWeight.bold : FontWeight.normal, color: isActive ? AppTheme.primaryColor : AppTheme.subTextColor)),
        ]),
      ),
    );
  }

  // FIX: Removed dead _buildCategoryItem method — was never called; _buildCategoryCard is the active equivalent.

  Widget _buildCategoryCard(BuildContext context, String title, String imageUrl, Color color, Widget screen) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => screen)),
      child: Container(
        width: 90, margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.25), blurRadius: 8, offset: const Offset(0, 4))]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(fit: StackFit.expand, children: [
            Image.network(imageUrl, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(color: color.withValues(alpha: 0.15))),
            Container(decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Colors.transparent, color.withValues(alpha: 0.85)]))),
            Positioned(bottom: 8, left: 0, right: 0,
              child: Text(title, textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
          ]),
        ),
      ),
    );
  }

  Widget _buildHealthyCard(String name, String price, String imageUrl) {
    return Container(
      width: 120, margin: const EdgeInsets.only(right: 10),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
        color: Colors.white.withValues(alpha: 0.2)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(fit: StackFit.expand, children: [
          Image.network(imageUrl, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: Colors.white24)),
          Positioned(bottom: 0, left: 0, right: 0,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withValues(alpha: 0.65)])),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(name, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                Text(price, style: const TextStyle(color: Colors.white70, fontSize: 10)),
              ]),
            )),
        ]),
      ),
    );
  }

  Widget _buildStoreCard(
    BuildContext context,
    String name,
    String type,
    String rating,
    String time,
    String delivery,
    String imageUrl,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const StoreListingScreen()),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.07),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Stack(
              children: [
                Container(
                  height: 140,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Center(
                        child: Icon(Icons.store, size: 50, color: Colors.grey),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10, right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient(),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.4), blurRadius: 8, offset: const Offset(0, 3))],
                    ),
                    child: const Text('الأكثر طلباً', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
                          const SizedBox(width: 3),
                          Text(rating, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.amber)),
                        ]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(type, style: const TextStyle(color: AppTheme.subTextColor, fontSize: 12)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _infoChip(Icons.access_time_rounded, time),
                      const SizedBox(width: 10),
                      _infoChip(Icons.delivery_dining_rounded, delivery),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: AppTheme.primaryColor),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.primaryColor, fontWeight: FontWeight.w500)),
      ]),
    );
  }

  Widget _buildProductCard(
    BuildContext context,
    String name,
    String restaurant,
    String price,
    String imagePath,
    Color accentColor,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const StoreListingScreen()),
        );
      },
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            Container(
              height: 120,
              width: double.infinity,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.1),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    child: Image.network(
                      imagePath,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Center(
                          child: Icon(
                            _getProductIcon(name),
                            size: 50,
                            color: accentColor,
                          ),
                        );
                      },
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$price ج.س',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Product Info
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    restaurant,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.subTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () {
                      Provider.of<CartProvider>(context, listen: false).addItem(
                        name, // using name as id for mock
                        name,
                        double.tryParse(price) ?? 0.0,
                        restaurant,
                        imagePath,
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تمت الإضافة للسلة'),
                          duration: Duration(seconds: 1),
                          backgroundColor: AppTheme.successColor,
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        Icon(Icons.add_shopping_cart, size: 16, color: accentColor),
                        const SizedBox(width: 4),
                        Text(
                          'إضافة للسلة',
                          style: TextStyle(
                            fontSize: 12,
                            color: accentColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getProductIcon(String name) {
    final lowerName = name.toLowerCase();
    if (lowerName.contains('برجر') || lowerName.contains('burger')) return Icons.lunch_dining;
    if (lowerName.contains('بيتزا') || lowerName.contains('pizza')) return Icons.local_pizza;
    if (lowerName.contains('شاورما') || lowerName.contains('shawarma')) return Icons.kebab_dining;
    if (lowerName.contains('فطار') || lowerName.contains('breakfast')) return Icons.egg_alt;
    if (lowerName.contains('مشويات') || lowerName.contains('grill')) return Icons.outdoor_grill;
    if (lowerName.contains('كنافة') || lowerName.contains('knafeh')) return Icons.icecream;
    if (lowerName.contains('بسبوسة') || lowerName.contains('basbousa')) return Icons.cake_outlined;
    if (lowerName.contains('جاتو') || lowerName.contains('cake')) return Icons.cake;
    if (lowerName.contains('مولن') || lowerName.contains('muffin')) return Icons.cookie;
    if (lowerName.contains('عصير') || lowerName.contains('juice')) return Icons.local_bar;
    if (lowerName.contains('لاتيه') || lowerName.contains('latte')) return Icons.coffee;
    if (lowerName.contains('شاي') || lowerName.contains('tea')) return Icons.emoji_food_beverage;
    if (lowerName.contains('موكا') || lowerName.contains('mocha')) return Icons.coffee_maker;
    return Icons.restaurant;
  }
}

class _PromotionsCarousel extends StatefulWidget {
  const _PromotionsCarousel();

  @override
  State<_PromotionsCarousel> createState() => _PromotionsCarouselState();
}

class _PromotionsCarouselState extends State<_PromotionsCarousel> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  Timer? _timer;
  List<BannerOffer> _banners = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBanners();
  }

  Future<void> _loadBanners() async {
    final banners = await DatabaseHelper().getBanners();
    if (mounted) {
      setState(() {
        _banners = banners;
        _isLoading = false;
      });
      _startTimer();
    }
  }

  void _startTimer() {
    if (_banners.isEmpty) return;
    _timer = Timer.periodic(const Duration(seconds: 4), (Timer timer) {
      if (_currentPage < _banners.length - 1) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }

      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeIn,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox(height: 150, child: Center(child: CircularProgressIndicator()));
    }
    
    if (_banners.isEmpty) {
      // Default promotional banners when DB is empty
      _banners = [
        BannerOffer(id: 'd1', title: 'خصم 50% على أول طلب! 🔥', imageUrl: 'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=800&q=80'),
        BannerOffer(id: 'd2', title: 'توصيل مجاني كل جمعة 🚴', imageUrl: 'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=800&q=80'),
        BannerOffer(id: 'd3', title: 'وجبتين بسعر واحدة 🍔', imageUrl: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=800&q=80'),
        BannerOffer(id: 'd4', title: 'حلويات طازجة يومياً 🍰', imageUrl: 'https://images.unsplash.com/photo-1578985545062-69928b1d9587?auto=format&fit=crop&w=800&q=80'),
      ];
    }

    return Column(
      children: [
        SizedBox(
          height: 160,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (int page) {
              setState(() {
                _currentPage = page;
              });
            },
            itemCount: _banners.length,
            itemBuilder: (context, index) {
              final banner = _banners[index];
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        banner.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: AppTheme.primaryColor.withValues(alpha: 0.2),
                          child: const Icon(Icons.image_not_supported, size: 50, color: Colors.grey),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.7),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        right: 20,
                        bottom: 20,
                        child: Text(
                          banner.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            _banners.length,
            (index) => AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              height: 8,
              width: _currentPage == index ? 24 : 8,
              decoration: BoxDecoration(
                color: _currentPage == index ? AppTheme.primaryColor : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ],
    );
  }
}


