import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/models/app_models.dart';
import 'package:mahmoud_delivery/models/database_helper.dart';
import 'package:mahmoud_delivery/screens/login_screen.dart';
import 'package:mahmoud_delivery/screens/admin/admin_home_tab.dart';
import 'package:mahmoud_delivery/screens/admin/admin_orders_tab.dart';
import 'package:mahmoud_delivery/screens/admin/admin_users_settings_tab.dart';
import 'package:mahmoud_delivery/screens/admin/admin_restaurants_tab.dart';
import 'package:mahmoud_delivery/screens/admin/admin_banners_tab.dart';
import 'package:mahmoud_delivery/screens/admin/admin_analytics_tab.dart';
import 'package:mahmoud_delivery/screens/admin/admin_heatmap_tab.dart';
import 'package:mahmoud_delivery/screens/admin/admin_drivers_tab.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> with TickerProviderStateMixin {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  List<Restaurant> _restaurants = [];
  List<Order> _orders = [];
  List<AppUser> _users = [];
  List<BannerOffer> _banners = [];
  Map<String, dynamic> _stats = {'orders_count': 0, 'total_revenue': 0.0, 'users_count': 0};
  bool _isLoading = true;
  bool _isRefreshing = false;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeOutCubic);
    _loadData();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  /// التحميل الأولي — يُظهر شاشة التحميل
  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final isAuthorized = await _verifyAdminAccess();
      if (!isAuthorized) {
        if (mounted) {
          _showSnack('غير مصرح لك بالدخول إلى لوحة التحكم', isError: true);
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
        }
        return;
      }
      
      await _fetchData();
      if (mounted) {
        setState(() => _isLoading = false);
        _fadeController.forward(from: 0);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showSnack('حدث خطأ أثناء تحميل البيانات', isError: true);
      }
    }
  }

  /// تحديث صامت — لا يُظهر شاشة تحميل (يُستخدم من التبويبات)
  Future<void> _silentRefresh() async {
    if (_isRefreshing || !mounted) return;
    _isRefreshing = true;
    try {
      await _fetchData();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) _showSnack('خطأ في التحديث', isError: true);
    } finally {
      _isRefreshing = false;
    }
  }

  Future<bool> _verifyAdminAccess() async {
    final prefs = await SharedPreferences.getInstance();
    final lastEmail = prefs.getString('last_logged_in_email');
    if (lastEmail == null || lastEmail.isEmpty) return false;
    
    final user = await _dbHelper.getUserByEmail(lastEmail);
    if (user == null || user.role != UserRole.admin) return false;
    
    return true;
  }

  Future<void> _fetchData() async {
    final results = await Future.wait([
      _dbHelper.getRestaurants(),
      _dbHelper.getAdminStats(),
      _dbHelper.getAllOrders(),
      _dbHelper.getAllUsers(),
      _dbHelper.getBanners(),
    ]);
    if (mounted) {
      _restaurants = results[0] as List<Restaurant>;
      _stats = results[1] as Map<String, dynamic>;
      _orders = results[2] as List<Order>;
      _users = results[3] as List<AppUser>;
      _banners = results[4] as List<BannerOffer>;
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(isError ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Text(msg, style: const TextStyle(color: Colors.white))),
      ]),
      backgroundColor: isError ? AppTheme.dangerColor : AppTheme.successColor,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Theme.of(context).cardColor,
        body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          ShaderMask(shaderCallback: (b) => AppTheme.primaryGradient().createShader(b),
            child: const Icon(Icons.admin_panel_settings, size: 64, color: Colors.white)),
          const SizedBox(height: 24),
          const SizedBox(width: 40, height: 40,
            child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation(AppTheme.primaryColor), strokeWidth: 3)),
          const SizedBox(height: 16),
          const Text('جاري تحميل لوحة التحكم...', style: TextStyle(color: AppTheme.subTextColor, fontSize: 14)),
        ])),
      );
    }

    return Theme(
      data: ThemeData.light().copyWith(
        scaffoldBackgroundColor: Theme.of(context).scaffoldBackgroundColor,
        tabBarTheme: const TabBarThemeData(
          indicator: UnderlineTabIndicator(borderSide: BorderSide(color: AppTheme.primaryColor, width: 3)),
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: Colors.grey,
        ),
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: DefaultTabController(
          length: 9,
          child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Theme.of(context).cardColor,
            foregroundColor: Theme.of(context).textTheme.bodyLarge!.color!,
            elevation: 0,
            title: Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.shield_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Text('لوحة تحكم محمود',
                style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 18)),
              if (_isRefreshing) ...[
                const SizedBox(width: 10),
                const SizedBox(width: 14, height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor)),
              ],
            ]),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: Container(
                color: Theme.of(context).cardColor,
                child: const TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: AppTheme.primaryColor,
                  unselectedLabelColor: Colors.grey,
                  indicatorColor: AppTheme.primaryColor,
                  labelPadding: EdgeInsets.symmetric(horizontal: 16),
                  tabs: [
                    Tab(icon: Icon(Icons.dashboard_rounded, size: 18), text: 'الرئيسية'),
                    Tab(icon: Icon(Icons.receipt_long_rounded, size: 18), text: 'الطلبات'),
                    Tab(icon: Icon(Icons.manage_accounts_rounded, size: 18), text: 'المستخدمون'),
                    Tab(icon: Icon(Icons.store_rounded, size: 18), text: 'المطاعم'),
                    Tab(icon: Icon(Icons.local_offer_rounded, size: 18), text: 'العروض'),
                    Tab(icon: Icon(Icons.auto_graph_rounded, size: 18), text: 'التحليلات'),
                    Tab(icon: Icon(Icons.map_rounded, size: 18), text: 'الخريطة'),
                    Tab(icon: Icon(Icons.delivery_dining_rounded, size: 18), text: 'السائقون'),
                    Tab(icon: Icon(Icons.admin_panel_settings_rounded, size: 18), text: 'الإعدادات'),
                  ],
                ),
              ),
            ),
          ),
          body: FadeTransition(
            opacity: _fadeAnim,
            child: TabBarView(
              physics: const BouncingScrollPhysics(),
              children: [
                AdminHomeTab(restaurants: _restaurants, orders: _orders, stats: _stats),
                AdminOrdersTab(
                  orders: _orders,
                  restaurants: _restaurants,
                  users: _users,
                  dbHelper: _dbHelper,
                  onRefresh: _silentRefresh,
                  showSnack: _showSnack,
                ),
                AdminUsersTab(users: _users, dbHelper: _dbHelper, onRefresh: _silentRefresh, showSnack: _showSnack),
                AdminRestaurantsTab(restaurants: _restaurants, dbHelper: _dbHelper, onRefresh: _silentRefresh, showSnack: _showSnack),
                AdminBannersTab(banners: _banners, dbHelper: _dbHelper, onRefresh: _silentRefresh, showSnack: _showSnack),
                AdminAnalyticsTab(dbHelper: _dbHelper),
                AdminHeatmapTab(dbHelper: _dbHelper),
                AdminDriversTab(dbHelper: _dbHelper),
                AdminSettingsTab(dbHelper: _dbHelper, onRefresh: _silentRefresh, showSnack: _showSnack),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: _loadData,
            backgroundColor: AppTheme.primaryColor,
            elevation: 8,
            child: const Icon(Icons.refresh_rounded, color: Colors.white),
          ),
          ),
        ),
      ),
    );
  }
}
