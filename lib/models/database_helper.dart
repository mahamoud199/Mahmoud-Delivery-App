import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart'; // Ù…ÙƒØªØ¨Ø© Ø§Ù„ØªØ¹Ø§Ù…Ù„ Ù…Ø¹ Ù‚ÙˆØ§Ø¹Ø¯ Ø¨ÙŠØ§Ù†Ø§Øª SQLite Ø§Ù„Ù…Ø­Ù„ÙŠØ©
import 'package:path/path.dart'; // Ù…ÙƒØªØ¨Ø© Ù„ØªØ­Ø¯ÙŠØ¯ Ù…Ø³Ø§Ø± Ø§Ù„Ù…Ù„ÙØ§Øª Ø¨Ø·Ø±ÙŠÙ‚Ø© Ø¢Ù…Ù†Ø©
import 'dart:convert'; // Ù…ÙƒØªØ¨Ø© Ù„Ù„ØªØ­ÙˆÙŠÙ„ Ø¨ÙŠÙ† Ø§Ù„Ù†ØµÙˆØµ ÙˆØ§Ù„Ø¨ÙŠØ§Ù†Ø§Øª Ø§Ù„Ø«Ù†Ø§Ø¦ÙŠØ© (Bytes)
import 'package:crypto/crypto.dart'; // Ù…ÙƒØªØ¨Ø© Ø§Ù„ØªØ´ÙÙŠØ±ØŒ Ù†Ø³ØªØ®Ø¯Ù…Ù‡Ø§ Ù„ØªØ´ÙÙŠØ± ÙƒÙ„Ù…Ø§Øª Ø§Ù„Ù…Ø±ÙˆØ± (SHA-256)
import 'package:mahmoud_delivery/models/app_models.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;
  static bool _productsFixed = false; // ignore: unused_field - used in getRestaurants()

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  // دالة تهيئة قاعدة البيانات وإنشاء الملف الخاص بها
  Future<Database> _initDatabase() async {
    // getDatabasesPath(): تحدد المسار الافتراضي المخصص لقواعد البيانات في الهاتف
    // join(): تقوم بدمج المسار مع اسم ملف قاعدة البيانات بطريقة متوافقة مع كل الأنظمة
    String path = join(await getDatabasesPath(), 'mahmoud_delivery_v16.db');
    return await openDatabase(
      path,
      version: 6,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS app_offers (
          id TEXT PRIMARY KEY, title TEXT, subtitle TEXT,
          countdown TEXT, gradient_colors TEXT, is_active INTEGER DEFAULT 1
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS app_coupons (
          id TEXT PRIMARY KEY, code TEXT, discount TEXT,
          color TEXT, is_active INTEGER DEFAULT 1
        )
      ''');
      await _insertInitialOffersAndCoupons(db);
    }
    if (oldVersion < 3) {
      // Add wallet & loyalty points
      try {
        await db.execute("ALTER TABLE users ADD COLUMN wallet_balance REAL DEFAULT 0.0");
        await db.execute("ALTER TABLE users ADD COLUMN loyalty_points INTEGER DEFAULT 0");
      } catch(e) {
        // Ignore if columns already exist
      }
    }
    if (oldVersion < 4) {
      await _createAnalyticsTables(db);
      await _insertAnalyticsMockData(db);
    }
    if (oldVersion < 5) {
      // wallet_transactions table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS wallet_transactions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id TEXT,
          type TEXT,
          amount REAL,
          description TEXT,
          created_at TEXT
        )
      ''');
      // parcels table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS parcels (
          id TEXT PRIMARY KEY,
          user_id TEXT,
          pickup_address TEXT,
          delivery_address TEXT,
          description TEXT,
          weight REAL,
          price REAL,
          status TEXT DEFAULT 'pending',
          created_at TEXT
        )
      ''');
    }
  }

  // Ø¯Ø§Ù„Ø© Ù„ØªØ´ÙÙŠØ± ÙƒÙ„Ù…Ø§Øª Ø§Ù„Ù…Ø±ÙˆØ± Ø¨Ø§Ø³ØªØ®Ø¯Ø§Ù… Ø®ÙˆØ§Ø±Ø²Ù…ÙŠØ© SHA-256
  // Ù„Ø§ ØªÙ‚Ù… Ø£Ø¨Ø¯Ø§Ù‹ Ø¨ØªØ®Ø²ÙŠÙ† ÙƒÙ„Ù…Ø§Øª Ø§Ù„Ù…Ø±ÙˆØ± ÙƒÙ†Øµ ØµØ±ÙŠØ­ ÙÙŠ Ù‚Ø§Ø¹Ø¯Ø© Ø§Ù„Ø¨ÙŠØ§Ù†Ø§Øª Ù„Ø­Ù…Ø§ÙŠØ© Ø®ØµÙˆØµÙŠØ© Ø§Ù„Ù…Ø³ØªØ®Ø¯Ù…ÙŠÙ†!
  String _hashPassword(String password) {
    var bytes = utf8.encode(password); // ØªØ­ÙˆÙŠÙ„ Ø§Ù„Ù†Øµ Ø¥Ù„Ù‰ Ø³Ù„Ø³Ù„Ø© Ù…Ù† Ø§Ù„Ø¨Ø§ÙŠØªØ§Øª
    var digest = sha256.convert(bytes); // ØªÙ…Ø±ÙŠØ± Ø§Ù„Ø¨Ø§ÙŠØªØ§Øª Ø¹Ù„Ù‰ Ø®ÙˆØ§Ø±Ø²Ù…ÙŠØ© Ø§Ù„ØªØ´ÙÙŠØ±
    return digest.toString(); // Ø¥Ø±Ø¬Ø§Ø¹ Ø§Ù„Ù†Øµ Ø§Ù„Ù…Ø´ÙØ±
  }

  Future _onCreate(Database db, int version) async {
    // Table for Users
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        full_name TEXT,
        email TEXT,
        phone TEXT,
        role TEXT,
        password TEXT,
        security_question TEXT,
        security_answer TEXT,
        wallet_balance REAL DEFAULT 0.0,
        loyalty_points INTEGER DEFAULT 0
      )
    ''');

    // Table for Restaurants
    await db.execute('''
      CREATE TABLE restaurants (
        id TEXT PRIMARY KEY,
        name TEXT,
        category TEXT,
        rating TEXT,
        delivery_time TEXT,
        delivery_fee TEXT,
        image_url TEXT
      )
    ''');

    // Table for Products
    await db.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        restaurant_id TEXT,
        name TEXT,
        description TEXT,
        price REAL,
        image_url TEXT
      )
    ''');

    // Table for Cart Items
    await db.execute('''
      CREATE TABLE cart (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id TEXT,
        name TEXT,
        price REAL,
        quantity INTEGER,
        image TEXT
      )
    ''');

    // Table for Addresses
    await db.execute('''
      CREATE TABLE addresses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        address_line TEXT,
        latitude REAL,
        longitude REAL,
        is_default INTEGER DEFAULT 0
      )
    ''');

    // Table for User Profile (local cache)
    await db.execute('''
      CREATE TABLE user_profile (
        uid TEXT PRIMARY KEY,
        name TEXT,
        email TEXT,
        phone TEXT,
        extra TEXT
      )
    ''');

    // Table for Orders
    await db.execute('''
      CREATE TABLE orders (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        restaurant_id TEXT,
        total_amount REAL,
        status TEXT,
        created_at TEXT
      )
    ''');

    // Table for Chat Messages
    await db.execute('''
      CREATE TABLE chats (
        id TEXT PRIMARY KEY,
        order_id TEXT,
        sender_id TEXT,
        text TEXT,
        timestamp TEXT
      )
    ''');

    // Table for Reviews
    await db.execute('''
      CREATE TABLE reviews (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        restaurant_id TEXT,
        rating REAL,
        comment TEXT,
        created_at TEXT
      )
    ''');

    // Table for Offers/Banners
    await db.execute('''
      CREATE TABLE offers_banners (
        id TEXT PRIMARY KEY,
        title TEXT,
        image_url TEXT
      )
    ''');

    await _insertMockData(db);

    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_offers (
        id TEXT PRIMARY KEY, title TEXT, subtitle TEXT,
        countdown TEXT, gradient_colors TEXT, is_active INTEGER DEFAULT 1
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_coupons (
        id TEXT PRIMARY KEY, code TEXT, discount TEXT,
        color TEXT, is_active INTEGER DEFAULT 1
      )
    ''');
    await _insertInitialOffersAndCoupons(db);

    // Wallet transactions table (v5)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS wallet_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT,
        type TEXT,
        amount REAL,
        description TEXT,
        created_at TEXT
      )
    ''');

    // Parcels table (v5)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS parcels (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        pickup_address TEXT,
        delivery_address TEXT,
        description TEXT,
        weight REAL,
        price REAL,
        status TEXT DEFAULT 'pending',
        created_at TEXT
      )
    ''');

    // Seed wallet transactions for cust_1
    final now = DateTime.now();
    await db.insert('wallet_transactions', {'user_id': 'cust_1', 'type': 'credit', 'amount': 250.0, 'description': 'Ø´Ø­Ù† Ø±ØµÙŠØ¯', 'created_at': now.subtract(const Duration(days: 7)).toIso8601String()});
    await db.insert('wallet_transactions', {'user_id': 'cust_1', 'type': 'debit', 'amount': 45.0, 'description': 'Ø·Ù„Ø¨ Ù…Ù† Ù…Ø·Ø¹Ù… Ø§Ù„Ø¨Ø±ÙƒØ©', 'created_at': now.subtract(const Duration(days: 5)).toIso8601String()});
    await db.insert('wallet_transactions', {'user_id': 'cust_1', 'type': 'credit', 'amount': 10.0, 'description': 'Ù†Ù‚Ø§Ø· ÙˆÙ„Ø§Ø¡ Ù…Ø­ÙˆÙ„Ø©', 'created_at': now.subtract(const Duration(days: 3)).toIso8601String()});
    await db.insert('wallet_transactions', {'user_id': 'cust_1', 'type': 'debit', 'amount': 72.0, 'description': 'Ø·Ù„Ø¨ Ù…Ù† Ø´Ø§ÙˆØ±Ù…Ø§ Ø¹Ù„Ù‰ Ø§Ù„ÙØ­Ù…', 'created_at': now.subtract(const Duration(days: 1)).toIso8601String()});

    // Saved cards table (v6)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS saved_cards (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT,
        card_holder TEXT,
        card_number_masked TEXT,
        expiry_month TEXT,
        expiry_year TEXT,
        card_type TEXT,
        is_default INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');

    // Analytics tables (v4)
    await _createAnalyticsTables(db);
    await _insertAnalyticsMockData(db);
  }

  Future _insertInitialOffersAndCoupons(Database db) async {
    try {
      final offers = [
        {'id': 'offer_1', 'title': 'خصم 50% على أول طلب!', 'subtitle': 'استخدم الكود DISCOUNT50 في الدفع', 'countdown': 'ينتهي في يومين', 'gradient_colors': '0xFFFF6B35,0xFFFF3B6A', 'is_active': 1},
        {'id': 'offer_2', 'title': 'توصيل مجاني كل جمعة 🚴', 'subtitle': 'على طلبات فوق 50 ج.س - كود: FREE_DELIVERY', 'countdown': 'متجدد أسبوعياً', 'gradient_colors': '0xFF11998E,0xFF38EF7D', 'is_active': 1},
        {'id': 'offer_3', 'title': 'وجبتين بسعر واحدة 🍔', 'subtitle': 'في قسم الوجبات السريعة كل يوم من 2-5 م', 'countdown': 'يومياً 2:00 - 5:00 م', 'gradient_colors': '0xFF4776E6,0xFF8E54E9', 'is_active': 1},
      ];
      final coupons = [
        {'id': 'coupon_1', 'code': 'MAHMOUD2026', 'discount': 'خصم 20 جنيه', 'color': '0xFFE53935', 'is_active': 1},
        {'id': 'coupon_2', 'code': 'FREE_DELIVERY', 'discount': 'توصيل مجاني', 'color': '0xFF00897B', 'is_active': 1},
        {'id': 'coupon_3', 'code': 'DISCOUNT50', 'discount': 'خصم 50% على الطلب', 'color': '0xFF7B1FA2', 'is_active': 1},
      ];
      for (var o in offers) {
        await db.insert('app_offers', o, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      for (var c in coupons) {
        await db.insert('app_coupons', c, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future _insertMockData(Database db) async {
    // ── Mock Users ──
    const mockSecQ = 'ما هو اسم حيوانك الأليف الأول؟';
    const mockSecA = 'قطة';
    await db.insert('users', {'id': 'admin_1', 'full_name': 'مدير محمود', 'email': 'admin@mahmoud.com', 'phone': '0900000000', 'role': 'admin', 'password': _hashPassword('Intsn99@'), 'security_question': mockSecQ, 'security_answer': mockSecA, 'wallet_balance': 0.0, 'loyalty_points': 0});
    await db.insert('users', {'id': 'cust_1', 'full_name': 'أحمد علي', 'email': 'ahmed@gmail.com', 'phone': '0911111111', 'role': 'customer', 'password': _hashPassword('12345678'), 'security_question': mockSecQ, 'security_answer': mockSecA, 'wallet_balance': 250.0, 'loyalty_points': 1200});
    await db.insert('users', {'id': 'cust_2', 'full_name': 'فاطمة محمد', 'email': 'fatima@gmail.com', 'phone': '0922222222', 'role': 'customer', 'password': _hashPassword('12345678'), 'security_question': mockSecQ, 'security_answer': mockSecA, 'wallet_balance': 50.0, 'loyalty_points': 300});
    await db.insert('users', {'id': 'driver_1', 'full_name': 'محمد عمر', 'email': 'driver1@mahmoud.com', 'phone': '0933333333', 'role': 'driver', 'password': _hashPassword('12345678'), 'security_question': mockSecQ, 'security_answer': mockSecA, 'wallet_balance': 0.0, 'loyalty_points': 0});
    await db.insert('users', {'id': 'driver_2', 'full_name': 'يوسف إبراهيم', 'email': 'driver2@mahmoud.com', 'phone': '0944444444', 'role': 'driver', 'password': _hashPassword('12345678'), 'security_question': mockSecQ, 'security_answer': mockSecA, 'wallet_balance': 0.0, 'loyalty_points': 0});

    // ── Mock Banners ──
    await db.insert('offers_banners', {'id': 'banner_1', 'title': 'خصم 50% على البرجر', 'image_url': 'https://images.unsplash.com/photo-1586190848861-99aa4a171e90?auto=format&fit=crop&w=1000&q=80'});
    await db.insert('offers_banners', {'id': 'banner_2', 'title': 'توصيل مجاني للحلويات', 'image_url': 'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=1000&q=80'});
    await db.insert('offers_banners', {'id': 'banner_3', 'title': 'عروض العائلة', 'image_url': 'https://images.unsplash.com/photo-1606131731446-5568d87113aa?auto=format&fit=crop&w=1000&q=80'});

    // ── Mock Restaurants ──
    final restaurants = [
      {
        'id': 'res_1',
        'name': 'مطعم البركة',
        'category': 'وجبات سريعة',
        'rating': '4.5',
        'delivery_time': '20-30 دقيقة',
        'delivery_fee': '15 ج.س',
        'image_url': 'https://images.unsplash.com/photo-1550547660-d9450f859349?auto=format&fit=crop&w=500&q=60' // Burger place
      },
      {
        'id': 'res_2',
        'name': 'شاورما على الفحم',
        'category': 'شاورما',
        'rating': '4.7',
        'delivery_time': '15-25 دقيقة',
        'delivery_fee': '10 ج.س',
        'image_url': 'https://images.unsplash.com/photo-1648820464295-dffdf86f1fc9?auto=format&fit=crop&w=500&q=60' // Shawarma
      },
      {
        'id': 'res_3',
        'name': 'بيتزا ستار',
        'category': 'بيتزا',
        'rating': '4.3',
        'delivery_time': '25-40 دقيقة',
        'delivery_fee': '20 ج.س',
        'image_url': 'https://images.unsplash.com/photo-1590947132387-155cc02f3212?auto=format&fit=crop&w=500&q=60' // Pizza
      },
      {
        'id': 'res_4',
        'name': 'حلويات الأصيل',
        'category': 'حلويات ومشروبات',
        'rating': '4.8',
        'delivery_time': '10-20 دقيقة',
        'delivery_fee': '8 ج.س',
        'image_url': 'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=500&q=60' // Desserts
      },
      {
        'id': 'res_5',
        'name': 'مطعم السندباد',
        'category': 'مأكولات بحرية',
        'rating': '4.6',
        'delivery_time': '30-45 دقيقة',
        'delivery_fee': '25 ج.س',
        'image_url': 'https://images.unsplash.com/photo-1599084942850-2f96c214bd95?auto=format&fit=crop&w=500&q=60' // Seafood
      },
      {
        'id': 'res_6',
        'name': 'مقهى وكافيتريا',
        'category': 'مشروبات',
        'rating': '4.9',
        'delivery_time': '10-15 دقيقة',
        'delivery_fee': '5 ج.س',
        'image_url': 'https://images.unsplash.com/photo-1509042239860-f550ce710b93?auto=format&fit=crop&w=500&q=60' // Drinks/Cafe
      },
    ];
    for (var res in restaurants) {
      await db.insert('restaurants', res);
    }

    // ── Mock Products ──
    final products = [
      // ── res_1: مطعم البركة ──
      {'id': 'p1', 'restaurant_id': 'res_1', 'name': 'برجر دجاج كرسبي', 'description': 'برجر دجاج مقرمش مع جبنة شيدر وصلصة سرية وخس طازج', 'price': 35.0, 'image_url': 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p2', 'restaurant_id': 'res_1', 'name': 'برجر لحم دبل', 'description': 'قطعتين لحم بقري طازج مع بصل مكرمل وجبنة', 'price': 55.0, 'image_url': 'https://images.unsplash.com/photo-1586816001966-79b736744398?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p3', 'restaurant_id': 'res_1', 'name': 'بطاطس بالجبنة', 'description': 'بطاطس مقلية ذهبية مغطاة بجبن الشيدر الذائب', 'price': 15.0, 'image_url': 'https://images.unsplash.com/photo-1576107246522-836f330663db?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p4', 'restaurant_id': 'res_1', 'name': 'دجاج بروستد', 'description': '4 قطع دجاج مقرمشة بتتبيلة حارة مع بطاطس وصوص', 'price': 50.0, 'image_url': 'https://images.unsplash.com/photo-1626645738196-c2a7c87a8f58?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p5', 'restaurant_id': 'res_1', 'name': 'وجبة فراخ كاملة', 'description': 'نصف دجاجة مشوية مع أرز وسلطة وخبز', 'price': 80.0, 'image_url': 'https://images.unsplash.com/photo-1598514982205-f36b96d1e8d4?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p6', 'restaurant_id': 'res_1', 'name': 'مشروب غازي', 'description': 'كولا / سبرايت / برتقال - علبة 350مل', 'price': 5.0, 'image_url': 'https://images.unsplash.com/photo-1622483767028-3f66f32aef97?auto=format&fit=crop&w=500&q=60'},

      // ── res_2: شاورما على الفحم ──
      {'id': 'p7', 'restaurant_id': 'res_2', 'name': 'شاورما دجاج صاروخ', 'description': 'شاورما دجاج بالثوم والمخلل في خبز صاج عربي', 'price': 18.0, 'image_url': 'https://images.unsplash.com/photo-1628840042765-356cda07504e?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p8', 'restaurant_id': 'res_2', 'name': 'شاورما لحم سبيشل', 'description': 'لحم بلدي مع طحينة وبقدونس وبصل وبهارات سرية', 'price': 25.0, 'image_url': 'https://images.unsplash.com/photo-1529006557810-274b9b2fc783?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p9', 'restaurant_id': 'res_2', 'name': 'شاورما مكس دبل', 'description': 'خليط دجاج ولحم بضعف الكمية مع صوص الثوم', 'price': 32.0, 'image_url': 'https://images.unsplash.com/photo-1561651823-34feb02250e4?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p10', 'restaurant_id': 'res_2', 'name': 'فلافل بالطحينة', 'description': 'كرات فلافل مقرمشة مع صوص الطحينة والبقدونس', 'price': 12.0, 'image_url': 'https://images.unsplash.com/photo-1593011314980-d02187d7f7bc?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p11', 'restaurant_id': 'res_2', 'name': 'عصير برتقال طازج', 'description': 'عصير برتقال طبيعي 100% بدون سكر', 'price': 12.0, 'image_url': 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p12', 'restaurant_id': 'res_2', 'name': 'حمص بالزيت', 'description': 'حمص ناعم مع زيت زيتون وبابريكا وخبز', 'price': 10.0, 'image_url': 'https://images.unsplash.com/photo-1601614343160-cbb181fa8b50?auto=format&fit=crop&w=500&q=60'},

      // ── res_3: بيتزا ستار ──
      {'id': 'p13', 'restaurant_id': 'res_3', 'name': 'بيتزا مارغريتا كلاسيك', 'description': 'صلصة طماطم إيطالية مع موزاريلا طازجة وريحان', 'price': 45.0, 'image_url': 'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p14', 'restaurant_id': 'res_3', 'name': 'بيتزا دجاج مشوي', 'description': 'قطع دجاج مشوي مع فلفل ملون وبصل وجبنة', 'price': 60.0, 'image_url': 'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p15', 'restaurant_id': 'res_3', 'name': 'بيتزا خضار', 'description': 'بيتزا نباتية بالفلفل والزيتون والمشروم والطماطم', 'price': 50.0, 'image_url': 'https://images.unsplash.com/photo-1604908176997-125f25cc6f3d?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p16', 'restaurant_id': 'res_3', 'name': 'لازانيا اللحم', 'description': 'طبقات معكرونة ولحم مفروم وبيشاميل بالجبنة', 'price': 70.0, 'image_url': 'https://images.unsplash.com/photo-1619894711823-7e4407df7428?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p17', 'restaurant_id': 'res_3', 'name': 'معكرونة أربع أجبان', 'description': 'معكرونة بيني مع صلصة أربع أجبان كريمية فاخرة', 'price': 55.0, 'image_url': 'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p18', 'restaurant_id': 'res_3', 'name': 'عصير ليمون نعناع', 'description': 'عصير ليمون طازج مع نعناع وسكر', 'price': 10.0, 'image_url': 'https://images.unsplash.com/photo-1513558161293-cdaf765ed2fd?auto=format&fit=crop&w=500&q=60'},

      // ── res_4: حلويات الأصيل ──
      {'id': 'p19', 'restaurant_id': 'res_4', 'name': 'تشيز كيك توت أزرق', 'description': 'تشيز كيك كريمي بصلصة التوت الأزرق الطازج', 'price': 40.0, 'image_url': 'https://images.unsplash.com/photo-1533134242443-d4fd215305ad?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p20', 'restaurant_id': 'res_4', 'name': 'كنافة بالجبن', 'description': 'كنافة شعرية مع جبن عكاوي وقطر وفستق', 'price': 30.0, 'image_url': 'https://images.unsplash.com/photo-1541656828590-b1ffc61c6b8c?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p21', 'restaurant_id': 'res_4', 'name': 'وافل بالشوكولاتة', 'description': 'وافل بلجيكي ساخن مع نوتيلا وآيس كريم وموز', 'price': 35.0, 'image_url': 'https://images.unsplash.com/photo-1562376552-0d160a2f142c?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p22', 'restaurant_id': 'res_4', 'name': 'كيك الشوكولاتة الداكنة', 'description': 'كيك شوكولاتة فاخر مع غاناش وكريمة مخفوقة', 'price': 50.0, 'image_url': 'https://images.unsplash.com/photo-1578985545062-69928b1d9587?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p23', 'restaurant_id': 'res_4', 'name': 'قهوة فرابيه', 'description': 'قهوة مثلجة مع كريمة وشوكولاتة - مشروب بارد', 'price': 20.0, 'image_url': 'https://images.unsplash.com/photo-1461023058943-07cb14ea8159?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p24', 'restaurant_id': 'res_4', 'name': 'ميلك شيك فراولة', 'description': 'ميلك شيك فراولة كثيف مع كريمة وقطع فراولة', 'price': 25.0, 'image_url': 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?auto=format&fit=crop&w=500&q=60'},

      // ── res_5: مطعم السندباد ──
      {'id': 'p25', 'restaurant_id': 'res_5', 'name': 'سمك مشوي فاخر', 'description': 'سمك قاروص طازج مشوي مع ليمون وثوم وأعشاب', 'price': 120.0, 'image_url': 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p26', 'restaurant_id': 'res_5', 'name': 'جمبري مقلي كريسبي', 'description': 'جمبري كبير مقلي بعجينة مقرمشة مع صوص تارتار', 'price': 90.0, 'image_url': 'https://images.unsplash.com/photo-1625938146369-adc83368bda7?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p27', 'restaurant_id': 'res_5', 'name': 'كاليماري محشوة', 'description': 'حلقات كاليماري محشوة بالجبن والأعشاب مع صلصة', 'price': 75.0, 'image_url': 'https://images.unsplash.com/photo-1599084942850-2f96c214bd95?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p28', 'restaurant_id': 'res_5', 'name': 'طاجن رأس الحانوت', 'description': 'طاجن بحري بخضار البحر المتوسط وتوابل مميزة', 'price': 100.0, 'image_url': 'https://images.unsplash.com/photo-1565557612260-845115c54530?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p29', 'restaurant_id': 'res_5', 'name': 'سلطة سيزر بالروبيان', 'description': 'سلطة سيزر طازجة مع روبيان مشوي وقطع خبز', 'price': 55.0, 'image_url': 'https://images.unsplash.com/photo-1550304943-4f24f54ddde9?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p30', 'restaurant_id': 'res_5', 'name': 'شوربة سمك', 'description': 'شوربة سمك كريمية دافئة مع خضار طازجة', 'price': 35.0, 'image_url': 'https://images.unsplash.com/photo-1548943487-a2e4e43b4850?auto=format&fit=crop&w=500&q=60'},

      // ── res_6: مقهى ومشروبات ──
      {'id': 'p31', 'restaurant_id': 'res_6', 'name': 'قهوة عربية', 'description': 'قهوة عربية أصيلة بالهيل والزعفران', 'price': 15.0, 'image_url': 'https://images.unsplash.com/photo-1578314675249-a6910f80cc4e?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p32', 'restaurant_id': 'res_6', 'name': 'شاي كرك', 'description': 'شاي كرك ساخن مطبوخ مع الحليب والهيل', 'price': 10.0, 'image_url': 'https://images.unsplash.com/photo-1561336313-0bd5e0b27ec8?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p33', 'restaurant_id': 'res_6', 'name': 'عصير مانجو', 'description': 'عصير مانجو طبيعي مثلج ومحلى', 'price': 18.0, 'image_url': 'https://images.unsplash.com/photo-1622597467812-32a84eb83279?auto=format&fit=crop&w=500&q=60'},
      {'id': 'p34', 'restaurant_id': 'res_6', 'name': 'موهيتو فراولة', 'description': 'موهيتو منعش بنكهة الفراولة والنعناع والليمون', 'price': 20.0, 'image_url': 'https://images.unsplash.com/photo-1556881286-fc6915169721?auto=format&fit=crop&w=500&q=60'},
    ];
    for (var prod in products) {
      await db.insert('products', prod);
    }

    // â”€â”€ Mock Orders (sample orders for demo) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    final now = DateTime.now();
    await db.insert('orders', {
      'id': 'ord_001_${now.millisecondsSinceEpoch}',
      'user_id': 'cust_1',
      'restaurant_id': 'res_1',
      'total_amount': 90.0,
      'status': 'delivered',
      'created_at': now.subtract(const Duration(hours: 2)).toIso8601String(),
    });
    await db.insert('orders', {
      'id': 'ord_002_${now.millisecondsSinceEpoch + 1}',
      'user_id': 'cust_2',
      'restaurant_id': 'res_2',
      'total_amount': 55.0,
      'status': 'preparing',
      'created_at': now.subtract(const Duration(minutes: 30)).toIso8601String(),
    });
    await db.insert('orders', {
      'id': 'ord_003_${now.millisecondsSinceEpoch + 2}',
      'user_id': 'cust_1',
      'restaurant_id': 'res_3',
      'total_amount': 120.0,
      'status': 'pending',
      'created_at': now.subtract(const Duration(minutes: 5)).toIso8601String(),
    });
  }

  // --- Methods ---

  // Products
  Future<void> addProduct(Product product) async {
    Database db = await database;
    await db.insert('products', product.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateProduct(Product product) async {
    Database db = await database;
    await db.update('products', product.toMap(), where: 'id = ?', whereArgs: [product.id]);
  }

  Future<void> deleteProduct(String productId) async {
    Database db = await database;
    await db.delete('products', where: 'id = ?', whereArgs: [productId]);
  }

  // Address Operations
  Future<List<Map<String, dynamic>>> getAddresses() async {
    Database db = await database;
    return await db.query('addresses');
  }

  // Banners / Offers Operations
  Future<List<BannerOffer>> getBanners() async {
    Database db = await database;
    final List<Map<String, dynamic>> maps = await db.query('offers_banners');
    return List.generate(maps.length, (i) => BannerOffer.fromMap(maps[i]));
  }

  Future<void> addBanner(BannerOffer banner) async {
    Database db = await database;
    await db.insert('offers_banners', banner.toMap());
  }

  Future<void> deleteBanner(String bannerId) async {
    Database db = await database;
    await db.delete('offers_banners', where: 'id = ?', whereArgs: [bannerId]);
  }

  Future<void> addAddress(Map<String, dynamic> addressData) async {
    Database db = await database;
    await db.insert('addresses', addressData);
  }

  Future<AppUser?> getUserById(String id) async {
    try {
      Database db = await database;
      List<Map<String, dynamic>> maps = await db.query('users', where: 'id = ?', whereArgs: [id]);
      if (maps.isNotEmpty) {
        return AppUser.fromMap(maps.first);
      }
      return null;
    } catch (e) {
      debugPrint(e.toString());
      return null;
    }
  }

  Future<void> saveUserProfile(Map<String, dynamic> profileData) async {
    Database db = await database;
    await db.insert('user_profile', {
      'uid': profileData['uid'] ?? '',
      'name': profileData['name'] ?? '',
      'email': profileData['email'] ?? '',
      'phone': profileData['phone'] ?? '',
      'extra': json.encode(profileData),
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    final uid = profileData['uid'];
    if (uid != null && uid.toString().isNotEmpty) {
      await db.update('users', {
        'full_name': profileData['name'] ?? '',
        'email': profileData['email'] ?? '',
        'phone': profileData['phone'] ?? '',
      }, where: 'id = ?', whereArgs: [uid]);
    }
  }

  // Auth
  Future<AppUser?> login(String email, String password) async {
    try {
      Database db = await database;
      String hashedPassword = _hashPassword(password);
      List<Map<String, dynamic>> results = await db.query(
        'users',
        where: 'email = ? AND password = ?',
        whereArgs: [email, hashedPassword],
      );
      if (results.isNotEmpty) return AppUser.fromMap(results.first);
      throw Exception('Ø§Ù„Ø¨Ø±ÙŠØ¯ Ø§Ù„Ø¥Ù„ÙƒØªØ±ÙˆÙ†ÙŠ Ø£Ùˆ ÙƒÙ„Ù…Ø© Ø§Ù„Ù…Ø±ÙˆØ± ØºÙŠØ± ØµØ­ÙŠØ­Ø©.');
    } catch (e) {
      if (e is Exception && e.toString() == 'Exception: Ø§Ù„Ø¨Ø±ÙŠØ¯ Ø§Ù„Ø¥Ù„ÙƒØªØ±ÙˆÙ†ÙŠ Ø£Ùˆ ÙƒÙ„Ù…Ø© Ø§Ù„Ù…Ø±ÙˆØ± ØºÙŠØ± ØµØ­ÙŠØ­Ø©.') {
        rethrow;
      }
      throw Exception('Ø­Ø¯Ø« Ø®Ø·Ø£ Ø£Ø«Ù†Ø§Ø¡ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„: $e');
    }
  }

  // Wallet & Loyalty Points
  Future<void> updateWalletBalance(String userId, double newBalance) async {
    try {
      Database db = await database;
      await db.update('users', {'wallet_balance': newBalance}, where: 'id = ?', whereArgs: [userId]);
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> updateLoyaltyPoints(String userId, int newPoints) async {
    try {
      Database db = await database;
      await db.update('users', {'loyalty_points': newPoints}, where: 'id = ?', whereArgs: [userId]);
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<AppUser?> registerUser(String fullName, String email, String password, {String role = 'customer', String? securityQuestion, String? securityAnswer}) async {
    try {
      Database db = await database;
      List<Map<String, dynamic>> existing = await db.query('users', where: 'email = ?', whereArgs: [email]);
      if (existing.isNotEmpty) throw Exception('Ø§Ù„Ø¨Ø±ÙŠØ¯ Ø§Ù„Ø¥Ù„ÙƒØªØ±ÙˆÙ†ÙŠ Ù…Ø³ØªØ®Ø¯Ù… Ø¨Ø§Ù„ÙØ¹Ù„.');

      String id = DateTime.now().millisecondsSinceEpoch.toString();
      Map<String, dynamic> userData = {
        'id': id,
        'full_name': fullName,
        'email': email,
        'phone': '',
        'role': role,
        'password': _hashPassword(password),
        'security_question': securityQuestion,
        'security_answer': securityAnswer,
        'wallet_balance': 0.0,
        'loyalty_points': 0,
      };
      await db.insert('users', userData);
      return AppUser.fromMap(userData);
    } catch (e) {
      if (e is Exception && e.toString() == 'Exception: Ø§Ù„Ø¨Ø±ÙŠØ¯ Ø§Ù„Ø¥Ù„ÙƒØªØ±ÙˆÙ†ÙŠ Ù…Ø³ØªØ®Ø¯Ù… Ø¨Ø§Ù„ÙØ¹Ù„.') {
        rethrow;
      }
      throw Exception('Ø­Ø¯Ø« Ø®Ø·Ø£ Ø£Ø«Ù†Ø§Ø¡ Ø§Ù„ØªØ³Ø¬ÙŠÙ„: $e');
    }
  }

  // Update User Password (for Forgot Password)
  Future<void> updateUserPassword(String userId, String newPassword) async {
    Database db = await database;
    await db.update(
      'users',
      {'password': _hashPassword(newPassword)},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  // Update Security Question
  Future<void> updateSecurityQuestion(String email, String question, String answer) async {
    Database db = await database;
    await db.update(
      'users',
      {
        'security_question': question,
        'security_answer': answer,
      },
      where: 'email = ?',
      whereArgs: [email],
    );
  }

  // Restaurants & Products
  Future<List<Restaurant>> getRestaurants() async {
    Database db = await database;
    if (!_productsFixed) {
      await _fixAndExpandProducts(db); // run once per session only
      _productsFixed = true;
    }
    final List<Map<String, dynamic>> maps = await db.query('restaurants');
    return List.generate(maps.length, (i) => Restaurant.fromMap(maps[i]));
  }

  Future<void> _fixAndExpandProducts(Database db) async {
    // List of premium food images for fallback
    final List<String> foodImages = [
      'assets/images/fast_food.png',
      'assets/images/pizza.png',
      'assets/images/shawarma.png',
      'assets/images/sweets.png',
      'assets/images/seafood.png',
      'assets/images/fast_food.png',
    ];

    try {
      // 1. Fix existing products
      final products = await db.query('products');
      for (int i = 0; i < products.length; i++) {
        String url = products[i]['image_url']?.toString() ?? '';
        if (url.isEmpty || !url.startsWith('http')) {
          await db.update(
            'products',
            {'image_url': foodImages[i % foodImages.length]},
            where: 'id = ?',
            whereArgs: [products[i]['id']]
          );
        }
      }

      // 2. Insert new products to restaurants that have low product count
      final restaurants = await db.query('restaurants');
      for (var res in restaurants) {
        final resId = res['id'];
        final resProducts = await db.query('products', where: 'restaurant_id = ?', whereArgs: [resId]);

        if (resProducts.length < 8) { // Add products if they have few
          final newProducts = [
            {'id': '${resId}_new1', 'restaurant_id': resId, 'name': 'ÙˆØ¬Ø¨Ø© Ù…Ø´ÙˆÙŠØ§Øª Ø¹Ø§Ø¦Ù„ÙŠØ©', 'description': 'ØªØ´ÙƒÙŠÙ„Ø© Ù…Ù† Ø§Ù„ÙƒØ¨Ø§Ø¨ ÙˆØ§Ù„ÙƒÙØªØ© Ø§Ù„Ø´Ø§Ù…ÙŠØ© ÙˆØ§Ù„Ø´ÙŠØ´ Ø·Ø§ÙˆÙˆÙ‚ Ù…Ø¹ Ø§Ù„Ø¨Ø·Ø§Ø·Ø³', 'price': 150.0, 'image_url': 'https://images.unsplash.com/photo-1529193591184-b1d58069ecdd?auto=format&fit=crop&w=500&q=60'},
            {'id': '${resId}_new2', 'restaurant_id': resId, 'name': 'Ø¨ÙŠØªØ²Ø§ Ù…Ø§Ø±ØºØ±ÙŠØªØ§ Ø¥ÙŠØ·Ø§Ù„ÙŠØ©', 'description': 'Ø¨ÙŠØªØ²Ø§ ØºÙ†ÙŠØ© Ø¨ØµÙ„ØµØ© Ø§Ù„Ø·Ù…Ø§Ø·Ù… Ø§Ù„Ø¥ÙŠØ·Ø§Ù„ÙŠØ© ÙˆØ¬Ø¨Ù†Ø© Ø§Ù„Ù…ÙˆØ²Ø§Ø±ÙŠÙ„Ø§', 'price': 65.0, 'image_url': 'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=500&q=60'},
            {'id': '${resId}_new3', 'restaurant_id': resId, 'name': 'Ø´Ø§ÙˆØ±Ù…Ø§ Ø¹Ø±Ø¨ÙŠ Ø¯Ø¨Ù„', 'description': 'Ø´Ø§ÙˆØ±Ù…Ø§ Ø¯Ø¬Ø§Ø¬ Ø£Ùˆ Ù„Ø­Ù… Ù…Ù‚Ø·Ø¹Ø© Ù…Ø¹ Ø¨Ø·Ø§Ø·Ø³ ÙˆÙ…Ø®Ù„Ù„ ÙˆØ«ÙˆÙ…ÙŠØ©', 'price': 45.0, 'image_url': 'https://images.unsplash.com/photo-1528735602780-2552fd46c7af?auto=format&fit=crop&w=500&q=60'},
            {'id': '${resId}_new4', 'restaurant_id': resId, 'name': 'Ø¹ØµÙŠØ± Ø¨Ø±ØªÙ‚Ø§Ù„ ÙˆÙ„ÙŠÙ…ÙˆÙ† ÙØ±ÙŠØ´', 'description': 'Ø¹ØµÙŠØ± Ø¨Ø±ØªÙ‚Ø§Ù„ Ø·Ø§Ø²Ø¬ Ù…Ù†Ø¹Ø´ Ù…Ø¹ Ù„Ù…Ø³Ø© Ù„ÙŠÙ…ÙˆÙ†', 'price': 15.0, 'image_url': 'https://images.unsplash.com/photo-1621263764928-df1444c5e859?auto=format&fit=crop&w=500&q=60'},
            {'id': '${resId}_new5', 'restaurant_id': resId, 'name': 'Ø³Ù„Ø·Ø© Ø³ÙŠØ²Ø± Ø¨Ø§Ù„Ø¯Ø¬Ø§Ø¬', 'description': 'Ø³Ù„Ø·Ø© Ø·Ø§Ø²Ø¬Ø© Ø¨ØµÙˆØµ Ø§Ù„Ø³ÙŠØ²Ø± Ø§Ù„Ù…Ù…ÙŠØ² ÙˆÙ‚Ø·Ø¹ Ø§Ù„Ø¯Ø¬Ø§Ø¬ Ø§Ù„Ù…Ø´ÙˆÙŠ', 'price': 30.0, 'image_url': 'https://images.unsplash.com/photo-1550304943-4f24f54ddde9?auto=format&fit=crop&w=500&q=60'},
            {'id': '${resId}_new6', 'restaurant_id': resId, 'name': 'Ø¨Ø±ÙˆØ³ØªØ¯ ÙƒØ±ÙŠØ³Ø¨ÙŠ', 'description': 'Ù‚Ø·Ø¹ Ø¯Ø¬Ø§Ø¬ Ù…Ù‚Ø±Ù…Ø´Ø© Ø¨ØªØªØ¨ÙŠÙ„Ø© Ø­Ø§Ø±Ø© Ø£Ùˆ Ø¹Ø§Ø¯ÙŠØ© Ù…Ø¹ Ø¨Ø·Ø§Ø·Ø³', 'price': 50.0, 'image_url': 'https://images.unsplash.com/photo-1569058242253-1df266ce4b19?auto=format&fit=crop&w=500&q=60'},
          ];
          for (var p in newProducts) {
            try {
              await db.insert('products', p, conflictAlgorithm: ConflictAlgorithm.ignore);
            } catch (e) {
              // FIX: Intentional — ConflictAlgorithm.ignore already handles duplicates;
              // any other DB error here is non-critical during migration seeding.
              debugPrint('Seed insert skipped: $e');
            }
          }
        }

        // 3. Fix restaurant images
        String rUrl = res['image_url']?.toString() ?? '';
        if (rUrl.isEmpty || !rUrl.startsWith('http')) {
          await db.update('restaurants',
              {'image_url': 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=500&q=60'},
              where: 'id = ?', whereArgs: [resId]);
        }
      }
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<List<Product>> getProducts(String restaurantId) async {
    Database db = await database;
    final List<Map<String, dynamic>> maps = await db.query('products', where: 'restaurant_id = ?', whereArgs: [restaurantId]);
    return List.generate(maps.length, (i) => Product.fromMap(maps[i]));
  }

  // Chat Operations
  Future<void> sendMessage(ChatMessage message) async {
    Database db = await database;
    await db.insert('chats', message.toMap());
  }

  Future<List<ChatMessage>> getChatMessages(String orderId) async {
    Database db = await database;
    final List<Map<String, dynamic>> maps = await db.query('chats', where: 'order_id = ?', whereArgs: [orderId], orderBy: 'timestamp ASC');
    return List.generate(maps.length, (i) => ChatMessage.fromMap(maps[i]));
  }

  // Review Operations
  Future<void> addReview(Review review) async {
    Database db = await database;
    await db.insert('reviews', review.toMap());
  }

  Future<List<Review>> getRestaurantReviews(String restaurantId) async {
    Database db = await database;
    final List<Map<String, dynamic>> maps = await db.query('reviews', where: 'restaurant_id = ?', whereArgs: [restaurantId]);
    return List.generate(maps.length, (i) => Review.fromMap(maps[i]));
  }

  // Admin: Analytics (Mock Data for demo)
  Future<Map<String, dynamic>> getAdminStats() async {
    try {
      Database db = await database;
      final ordersCount = Sqflite.firstIntValue(await db.rawQuery("SELECT COUNT(*) FROM orders WHERE id NOT LIKE 'analytics_ord_%' AND id NOT LIKE 'ord_00%'")) ?? 0;
      final result = await db.rawQuery("SELECT SUM(total_amount) as total FROM orders WHERE id NOT LIKE 'analytics_ord_%' AND id NOT LIKE 'ord_00%'");
      final totalRevenue = result.isNotEmpty && result.first['total'] != null 
          ? (result.first['total'] as num).toDouble() 
          : 0.0;
      final usersCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM users')) ?? 0;
      
      return {
        'orders_count': ordersCount,
        'total_revenue': totalRevenue,
        'users_count': usersCount,
      };
    } catch (e) {
      debugPrint(e.toString());
      return {
        'orders_count': 0,
        'total_revenue': 0.0,
        'users_count': 0,
      };
    }
  }

  // Admin Orders & Users
  Future<List<Order>> getAllOrders() async {
    try {
      Database db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        'orders',
        where: "id NOT LIKE 'analytics_ord_%' AND id NOT LIKE 'ord_00%'",
        orderBy: 'created_at DESC'
      );
      return List.generate(maps.length, (i) {
        return Order(
          id: maps[i]['id']?.toString() ?? '',
          userId: maps[i]['user_id']?.toString() ?? '',
          restaurantId: maps[i]['restaurant_id']?.toString() ?? '',
          items: [], // Mocking empty items as we don't store them fully currently
          totalAmount: maps[i]['total_amount'] is num ? (maps[i]['total_amount'] as num).toDouble() : 0.0,
          status: maps[i]['status']?.toString() ?? 'pending',
          createdAt: maps[i]['created_at'] != null ? DateTime.tryParse(maps[i]['created_at']) ?? DateTime.now() : DateTime.now(),
        );
      });
    } catch (e) {
      debugPrint(e.toString());
      return [];
    }
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    try {
      Database db = await database;
      await db.update('orders', {'status': status}, where: 'id = ?', whereArgs: [orderId]);
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  // Admin: Delete a single order
  Future<void> deleteOrder(String orderId) async {
    try {
      Database db = await database;
      await db.delete('orders', where: 'id = ?', whereArgs: [orderId]);
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<List<AppUser>> getAllUsers() async {
    try {
      Database db = await database;
      final List<Map<String, dynamic>> maps = await db.query('users');
      return List.generate(maps.length, (i) => AppUser.fromMap(maps[i]));
    } catch (e) {
      debugPrint(e.toString());
      return [];
    }
  }

  // Get user by email
  Future<AppUser?> getUserByEmail(String email) async {
    try {
      Database db = await database;
      final maps = await db.query('users', where: 'email = ?', whereArgs: [email], limit: 1);
      if (maps.isEmpty) return null;
      return AppUser.fromMap(maps.first);
    } catch (e) {
      debugPrint(e.toString());
      return null;
    }
  }

  // Get user profile as map (used by orders history)
  Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      Database db = await database;
      final maps = await db.query('user_profile', limit: 1);
      if (maps.isEmpty) return null;

      final Map<String, dynamic> result = Map<String, dynamic>.from(maps.first);
      if (result['extra'] != null) {
        try {
          final extra = json.decode(result['extra']);
          result.addAll(Map<String, dynamic>.from(extra));
        } catch (_) {}
      }
      return result;
    } catch (e) {
      debugPrint(e.toString());
      return null;
    }
  }

  // Admin: Update user role
  Future<void> updateUserRole(String userId, String newRole) async {
    try {
      Database db = await database;
      await db.update('users', {'role': newRole}, where: 'id = ?', whereArgs: [userId]);
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  // Admin: Delete a user
  Future<void> deleteUser(String userId) async {
    try {
      Database db = await database;
      await db.delete('users', where: 'id = ?', whereArgs: [userId]);
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  // Admin: Add a new restaurant
  Future<void> addRestaurant(Restaurant restaurant) async {
    try {
      Database db = await database;
      await db.insert('restaurants', restaurant.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  // Admin: Delete a restaurant and its products
  Future<void> deleteRestaurant(String restaurantId) async {
    try {
      Database db = await database;
      await db.delete('products', where: 'restaurant_id = ?', whereArgs: [restaurantId]);
      await db.delete('restaurants', where: 'id = ?', whereArgs: [restaurantId]);
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  // Admin: Delete all orders
  Future<void> deleteAllOrders() async {
    try {
      Database db = await database;
      await db.delete('orders');
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  // Admin: Get products count for a restaurant
  Future<int> getProductsCount(String restaurantId) async {
    try {
      Database db = await database;
      final result = await db.rawQuery('SELECT COUNT(*) FROM products WHERE restaurant_id = ?', [restaurantId]);
      return Sqflite.firstIntValue(result) ?? 0;
    } catch (e) {
      return 0;
    }
  }

  // Save a new order to the database
  Future<String> saveOrder({
    required String userId,
    required String restaurantId,
    required double totalAmount,
    required String status,
  }) async {
    try {
      Database db = await database;
      final orderId = 'ord_${DateTime.now().millisecondsSinceEpoch}';
      await db.insert('orders', {
        'id': orderId,
        'user_id': userId,
        'restaurant_id': restaurantId,
        'total_amount': totalAmount,
        'status': status,
        'created_at': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      return orderId;
    } catch (e) {
      debugPrint(e.toString());
      return 'ord_${DateTime.now().millisecondsSinceEpoch}';
    }
  }

  // Get orders for a specific user
  Future<List<Order>> getUserOrders(String userId) async {
    try {
      Database db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        'orders',
        where: "user_id = ? AND id NOT LIKE 'analytics_ord_%' AND id NOT LIKE 'ord_00%'",
        whereArgs: [userId],
        orderBy: 'created_at DESC',
      );
      return List.generate(maps.length, (i) {
        return Order(
          id: maps[i]['id']?.toString() ?? '',
          userId: maps[i]['user_id']?.toString() ?? '',
          restaurantId: maps[i]['restaurant_id']?.toString() ?? '',
          items: [],
          totalAmount: maps[i]['total_amount'] is num ? (maps[i]['total_amount'] as num).toDouble() : 0.0,
          status: maps[i]['status']?.toString() ?? 'pending',
          createdAt: maps[i]['created_at'] != null
              ? DateTime.tryParse(maps[i]['created_at']) ?? DateTime.now()
              : DateTime.now(),
        );
      });
    } catch (e) {
      debugPrint(e.toString());
      return [];
    }
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  //  Analytics Tables & Mock Data (v4)
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  Future _createAnalyticsTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS driver_performance (
        driver_id TEXT PRIMARY KEY,
        driver_name TEXT,
        avg_delivery_minutes REAL DEFAULT 0,
        customer_rating REAL DEFAULT 0,
        completed_orders INTEGER DEFAULT 0,
        performance_score REAL DEFAULT 0,
        reward_tier TEXT DEFAULT 'none',
        reward_amount REAL DEFAULT 0,
        total_cancelled_orders INTEGER DEFAULT 0,
        on_time_percentage REAL DEFAULT 95
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS order_locations (
        id TEXT PRIMARY KEY,
        area_name TEXT,
        latitude REAL,
        longitude REAL,
        order_count INTEGER DEFAULT 0,
        total_revenue REAL DEFAULT 0
      )
    ''');
  }

  Future _insertAnalyticsMockData(Database db) async {
    try {
      // â”€â”€ Driver Performance Data â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
      final drivers = [
        {'driver_id': 'driver_1', 'driver_name': 'Ù…Ø­Ù…Ø¯ Ø¹Ù…Ø±', 'avg_delivery_minutes': 22.5, 'customer_rating': 4.8, 'completed_orders': 347, 'performance_score': 94.2, 'reward_tier': 'gold', 'reward_amount': 500.0, 'total_cancelled_orders': 3, 'on_time_percentage': 97.5},
        {'driver_id': 'driver_2', 'driver_name': 'ÙŠÙˆØ³Ù Ø¥Ø¨Ø±Ø§Ù‡ÙŠÙ…', 'avg_delivery_minutes': 28.3, 'customer_rating': 4.5, 'completed_orders': 289, 'performance_score': 82.7, 'reward_tier': 'silver', 'reward_amount': 300.0, 'total_cancelled_orders': 7, 'on_time_percentage': 91.2},
        {'driver_id': 'driver_3', 'driver_name': 'Ø£Ø­Ù…Ø¯ Ø­Ø³Ù†', 'avg_delivery_minutes': 25.0, 'customer_rating': 4.6, 'completed_orders': 412, 'performance_score': 88.5, 'reward_tier': 'silver', 'reward_amount': 300.0, 'total_cancelled_orders': 5, 'on_time_percentage': 93.8},
        {'driver_id': 'driver_4', 'driver_name': 'Ø¹Ø¨Ø¯Ø§Ù„Ø±Ø­Ù…Ù† Ø®Ø§Ù„Ø¯', 'avg_delivery_minutes': 19.8, 'customer_rating': 4.9, 'completed_orders': 523, 'performance_score': 96.1, 'reward_tier': 'gold', 'reward_amount': 500.0, 'total_cancelled_orders': 2, 'on_time_percentage': 98.1},
        {'driver_id': 'driver_5', 'driver_name': 'Ù…Ø¹ØªØ² Ø¨Ù„Ø§Ù„', 'avg_delivery_minutes': 35.2, 'customer_rating': 3.9, 'completed_orders': 156, 'performance_score': 65.3, 'reward_tier': 'bronze', 'reward_amount': 100.0, 'total_cancelled_orders': 12, 'on_time_percentage': 82.4},
        {'driver_id': 'driver_6', 'driver_name': 'Ø·Ø§Ø±Ù‚ Ø³Ø¹ÙŠØ¯', 'avg_delivery_minutes': 31.0, 'customer_rating': 4.2, 'completed_orders': 201, 'performance_score': 73.8, 'reward_tier': 'bronze', 'reward_amount': 100.0, 'total_cancelled_orders': 9, 'on_time_percentage': 87.6},
        {'driver_id': 'driver_7', 'driver_name': 'Ø¹Ù…Ø§Ø± ÙØ§Ø±ÙˆÙ‚', 'avg_delivery_minutes': 42.1, 'customer_rating': 3.4, 'completed_orders': 98, 'performance_score': 48.5, 'reward_tier': 'warning', 'reward_amount': 0.0, 'total_cancelled_orders': 18, 'on_time_percentage': 71.3},
        {'driver_id': 'driver_8', 'driver_name': 'Ø­Ø³Ø§Ù… Ø§Ù„Ø¯ÙŠÙ†', 'avg_delivery_minutes': 24.0, 'customer_rating': 4.7, 'completed_orders': 378, 'performance_score': 91.0, 'reward_tier': 'gold', 'reward_amount': 500.0, 'total_cancelled_orders': 4, 'on_time_percentage': 95.7},
      ];
      for (var d in drivers) {
        await db.insert('driver_performance', d, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      // â”€â”€ Order Locations (Khartoum areas) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
      final locations = [
        {'id': 'loc_1',  'area_name': 'ÙˆØ³Ø· Ø§Ù„Ø®Ø±Ø·ÙˆÙ…',     'latitude': 15.5880, 'longitude': 32.5346, 'order_count': 245, 'total_revenue': 18750.0},
        {'id': 'loc_2',  'area_name': 'Ø§Ù„Ø±ÙŠØ§Ø¶',           'latitude': 15.5650, 'longitude': 32.5590, 'order_count': 189, 'total_revenue': 14200.0},
        {'id': 'loc_3',  'area_name': 'Ø§Ù„Ù…Ø¹Ù…ÙˆØ±Ø©',         'latitude': 15.5780, 'longitude': 32.5100, 'order_count': 167, 'total_revenue': 12500.0},
        {'id': 'loc_4',  'area_name': 'Ø£Ù… Ø¯Ø±Ù…Ø§Ù† Ø§Ù„Ù…Ø±ÙƒØ²',  'latitude': 15.6167, 'longitude': 32.4833, 'order_count': 312, 'total_revenue': 23400.0},
        {'id': 'loc_5',  'area_name': 'Ø¨Ø­Ø±ÙŠ',             'latitude': 15.6440, 'longitude': 32.5340, 'order_count': 198, 'total_revenue': 15800.0},
        {'id': 'loc_6',  'area_name': 'Ø§Ù„Ø£Ø²Ù‡Ø±ÙŠ',          'latitude': 15.5520, 'longitude': 32.5420, 'order_count': 134, 'total_revenue': 10100.0},
        {'id': 'loc_7',  'area_name': 'Ø§Ù„ØµØ­Ø§ÙØ©',          'latitude': 15.5400, 'longitude': 32.5650, 'order_count': 276, 'total_revenue': 20800.0},
        {'id': 'loc_8',  'area_name': 'Ø§Ù„Ø·Ø§Ø¦Ù',           'latitude': 15.5300, 'longitude': 32.5800, 'order_count': 95,  'total_revenue': 7100.0},
        {'id': 'loc_9',  'area_name': 'Ø¬Ø¨Ø±Ø©',             'latitude': 15.5100, 'longitude': 32.5700, 'order_count': 78,  'total_revenue': 5800.0},
        {'id': 'loc_10', 'area_name': 'Ø§Ù„Ø®Ø±Ø·ÙˆÙ… 2',        'latitude': 15.5750, 'longitude': 32.5600, 'order_count': 156, 'total_revenue': 11700.0},
        {'id': 'loc_11', 'area_name': 'Ø£Ø±ÙƒÙˆÙŠØª',           'latitude': 15.5600, 'longitude': 32.5500, 'order_count': 203, 'total_revenue': 16200.0},
        {'id': 'loc_12', 'area_name': 'Ø§Ù„Ù…Ù†Ø´ÙŠØ©',          'latitude': 15.5950, 'longitude': 32.5200, 'order_count': 142, 'total_revenue': 10600.0},
        {'id': 'loc_13', 'area_name': 'Ø¨Ø±ÙŠ',              'latitude': 15.6100, 'longitude': 32.5700, 'order_count': 118, 'total_revenue': 8900.0},
        {'id': 'loc_14', 'area_name': 'Ø§Ù„Ø¯ÙŠÙˆÙ… Ø§Ù„Ø´Ø±Ù‚ÙŠØ©',   'latitude': 15.5850, 'longitude': 32.5550, 'order_count': 89,  'total_revenue': 6700.0},
        {'id': 'loc_15', 'area_name': 'Ø£Ø¨Ùˆ Ø¢Ø¯Ù…',          'latitude': 15.6250, 'longitude': 32.4950, 'order_count': 67,  'total_revenue': 5000.0},
      ];
      for (var loc in locations) {
        await db.insert('order_locations', loc, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      // â”€â”€ Extended Orders for Analytics (last 14 days) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
      final now = DateTime.now();
      final rng = [65, 120, 45, 90, 78, 55, 110, 85, 95, 42, 130, 70, 88, 105];
      final amounts = [1250.0, 2340.0, 980.0, 1890.0, 1560.0, 1100.0, 2100.0, 1750.0, 1920.0, 870.0, 2560.0, 1430.0, 1780.0, 2150.0];
      final statuses = ['delivered', 'delivered', 'delivered', 'delivered', 'delivered', 'preparing', 'delivered', 'delivered', 'pending', 'delivered', 'delivered', 'out_for_delivery', 'delivered', 'delivered'];
      final resIds = ['res_1', 'res_2', 'res_3', 'res_4', 'res_5'];
      final userIds = ['cust_1', 'cust_2'];
      int counter = 100;
      for (int day = 0; day < 14; day++) {
        final d = now.subtract(Duration(days: 13 - day));
        final ordersToday = (rng[day] / 20).ceil();
        for (int j = 0; j < ordersToday; j++) {
          counter++;
          final orderTime = DateTime(d.year, d.month, d.day, 8 + (j * 2) % 14, (j * 17) % 60);
          await db.insert('orders', {
            'id': 'analytics_ord_$counter',
            'user_id': userIds[j % 2],
            'restaurant_id': resIds[j % 5],
            'total_amount': amounts[day] / ordersToday,
            'status': statuses[day],
            'created_at': orderTime.toIso8601String(),
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  //  Analytics Query Methods
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  /// Ø¬Ù„Ø¨ Ø£Ø¯Ø§Ø¡ Ø¬Ù…ÙŠØ¹ Ø§Ù„Ø³Ø§Ø¦Ù‚ÙŠÙ†
  Future<List<DriverPerformance>> getDriverPerformances() async {
    try {
      Database db = await database;
      final maps = await db.query('driver_performance', orderBy: 'performance_score DESC');
      return maps.map((m) => DriverPerformance.fromMap(m)).toList();
    } catch (e) {
      debugPrint(e.toString());
      return [];
    }
  }

  /// ØªØ­Ø¯ÙŠØ« Ø£Ø¯Ø§Ø¡ Ø³Ø§Ø¦Ù‚
  Future<void> updateDriverPerformance(DriverPerformance dp) async {
    try {
      Database db = await database;
      await db.update('driver_performance', dp.toMap(), where: 'driver_id = ?', whereArgs: [dp.driverId]);
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  /// Ø¬Ù„Ø¨ Ù…ÙˆØ§Ù‚Ø¹ Ø§Ù„Ø·Ù„Ø¨Ø§Øª Ù„Ù„Ø®Ø±ÙŠØ·Ø© Ø§Ù„Ø­Ø±Ø§Ø±ÙŠØ©
  Future<List<OrderLocation>> getOrderLocations() async {
    try {
      Database db = await database;
      final maps = await db.query('order_locations', orderBy: 'order_count DESC');
      return maps.map((m) => OrderLocation.fromMap(m)).toList();
    } catch (e) {
      debugPrint(e.toString());
      return [];
    }
  }

  /// Ù…Ø¨ÙŠØ¹Ø§Øª Ø¢Ø®Ø± N ÙŠÙˆÙ… (Ù„Ù„Ø±Ø³Ù… Ø§Ù„Ø¨ÙŠØ§Ù†ÙŠ)
  Future<List<SalesData>> getSalesByDay({int days = 14}) async {
    try {
      Database db = await database;
      final now = DateTime.now();
      final start = now.subtract(Duration(days: days));
      final maps = await db.rawQuery('''
        SELECT DATE(created_at) as day, SUM(total_amount) as total, COUNT(*) as cnt
        FROM orders
        WHERE created_at >= ? AND id NOT LIKE 'analytics_ord_%' AND id NOT LIKE 'ord_00%'
        GROUP BY DATE(created_at)
        ORDER BY day ASC
      ''', [start.toIso8601String()]);

      return maps.map((m) => SalesData(
        date: DateTime.parse(m['day'].toString()),
        totalSales: (m['total'] as num?)?.toDouble() ?? 0.0,
        orderCount: (m['cnt'] as num?)?.toInt() ?? 0,
      )).toList();
    } catch (e) {
      debugPrint(e.toString());
      return [];
    }
  }

  /// Ù…Ø¨ÙŠØ¹Ø§Øª Ø­Ø³Ø¨ Ø§Ù„Ø³Ø§Ø¹Ø© (Ù„Ù…Ø¹Ø±ÙØ© Ø£ÙˆÙ‚Ø§Øª Ø§Ù„Ø°Ø±ÙˆØ©)
  Future<List<HourlyData>> getSalesByHour() async {
    try {
      Database db = await database;
      final maps = await db.rawQuery('''
        SELECT CAST(strftime('%H', created_at) AS INTEGER) as hr,
               COUNT(*) as cnt,
               SUM(total_amount) as total
        FROM orders
        WHERE id NOT LIKE 'analytics_ord_%' AND id NOT LIKE 'ord_00%'
        GROUP BY hr ORDER BY hr ASC
      ''');
      final Map<int, HourlyData> hourMap = {};
      for (int i = 0; i < 24; i++) {
        hourMap[i] = HourlyData(hour: i, orderCount: 0, totalAmount: 0);
      }
      for (var m in maps) {
        final hr = (m['hr'] as num?)?.toInt() ?? 0;
        hourMap[hr] = HourlyData(
          hour: hr,
          orderCount: (m['cnt'] as num?)?.toInt() ?? 0,
          totalAmount: (m['total'] as num?)?.toDouble() ?? 0.0,
        );
      }
      return hourMap.values.toList();
    } catch (e) {
      return List.generate(24, (i) => HourlyData(hour: i, orderCount: 0, totalAmount: 0));
    }
  }

  /// Ø­Ø³Ø§Ø¨ Ø§Ù„ØªÙ†Ø¨Ø¤Ø§Øª Ø¨Ø§Ù„Ù…Ø¨ÙŠØ¹Ø§Øª (Moving Average + Trend)
  Future<List<SalesData>> getPredictedSales({int futureDays = 7}) async {
    try {
      final historicData = await getSalesByDay(days: 14);
      if (historicData.isEmpty) return [];
      const window = 3;
      final List<double> movingAvg = [];
      for (int i = 0; i < historicData.length; i++) {
        if (i < window - 1) {
          movingAvg.add(historicData[i].totalSales);
        } else {
          double sum = 0;
          for (int j = i - window + 1; j <= i; j++) {
            sum += historicData[j].totalSales;
          }
          movingAvg.add(sum / window);
        }
      }
      final trendWindow = historicData.length >= 5 ? 5 : historicData.length;
      double trendSlope = 0;
      if (trendWindow >= 2) {
        trendSlope = (movingAvg.last - movingAvg[movingAvg.length - trendWindow]) / trendWindow;
      }
      final lastDate = historicData.last.date;
      final lastAvg = movingAvg.last;
      final List<SalesData> predictions = [];
      for (int i = 1; i <= futureDays; i++) {
        final weekday = lastDate.add(Duration(days: i)).weekday;
        double weekendFactor = (weekday == 5 || weekday == 6) ? 1.25 : 1.0;
        double predicted = (lastAvg + trendSlope * i) * weekendFactor;
        if (predicted < 0) predicted = lastAvg * 0.5;
        predictions.add(SalesData(date: lastDate.add(Duration(days: i)), totalSales: predicted, orderCount: (predicted / 80).round(), isPrediction: true));
      }
      return predictions;
    } catch (e) { return []; }
  }
}

// Extension with Offers and Coupons CRUD â€” appended in DB v2
extension OffersCouponsCrud on DatabaseHelper {
  Future<List<AppOffer>> getOffers() async {
    try {
      Database db = await database;
      final maps = await db.query('app_offers', orderBy: 'rowid ASC');
      return maps.map((m) => AppOffer.fromMap(m)).toList();
    } catch (e) { return []; }
  }

  Future<void> addOffer(AppOffer offer) async {
    try {
      Database db = await database;
      await db.insert('app_offers', offer.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) { debugPrint(e.toString()); }
  }

  Future<void> updateOffer(AppOffer offer) async {
    try {
      Database db = await database;
      await db.update('app_offers', offer.toMap(), where: 'id = ?', whereArgs: [offer.id]);
    } catch (e) { debugPrint(e.toString()); }
  }

  Future<void> deleteOffer(String offerId) async {
    try {
      Database db = await database;
      await db.delete('app_offers', where: 'id = ?', whereArgs: [offerId]);
    } catch (e) { debugPrint(e.toString()); }
  }

  Future<List<AppCoupon>> getCoupons() async {
    try {
      Database db = await database;
      final maps = await db.query('app_coupons', orderBy: 'rowid ASC');
      return maps.map((m) => AppCoupon.fromMap(m)).toList();
    } catch (e) { return []; }
  }

  Future<void> addCoupon(AppCoupon coupon) async {
    try {
      Database db = await database;
      await db.insert('app_coupons', coupon.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) { debugPrint(e.toString()); }
  }

  Future<void> updateCoupon(AppCoupon coupon) async {
    try {
      Database db = await database;
      await db.update('app_coupons', coupon.toMap(), where: 'id = ?', whereArgs: [coupon.id]);
    } catch (e) { debugPrint(e.toString()); }
  }

  Future<void> deleteCoupon(String couponId) async {
    try {
      Database db = await database;
      await db.delete('app_coupons', where: 'id = ?', whereArgs: [couponId]);
    } catch (e) { debugPrint(e.toString()); }
  }

  /// Ø¥Ù†Ø´Ø§Ø¡ Ø·Ù„Ø¨ Ø¬Ø¯ÙŠØ¯ ÙÙŠ Ù‚Ø§Ø¹Ø¯Ø© Ø§Ù„Ø¨ÙŠØ§Ù†Ø§Øª
  Future<void> createOrder(Order order) async {
    try {
      Database db = await database;
      await db.insert('orders', {
        'id': order.id,
        'user_id': order.userId,
        'restaurant_id': order.restaurantId,
        'total_amount': order.totalAmount,
        'status': order.status,
        'created_at': order.createdAt.toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) { debugPrint(e.toString()); }
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  //  Wallet Transactions â€” Ù…Ø¹Ø§Ù…Ù„Ø§Øª Ø§Ù„Ù…Ø­ÙØ¸Ø©
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  /// Ø¬Ù„Ø¨ Ø³Ø¬Ù„ Ù…Ø¹Ø§Ù…Ù„Ø§Øª Ø§Ù„Ù…Ø­ÙØ¸Ø© Ù„Ù„Ù…Ø³ØªØ®Ø¯Ù…
  Future<List<Map<String, dynamic>>> getWalletTransactions(String userId) async {
    final db = await database;
    final rows = await db.query(
      'wallet_transactions',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
      limit: 50,
    );
    return rows;
  }

  /// Ø¥Ø¶Ø§ÙØ© Ù…Ø¹Ø§Ù…Ù„Ø© Ù…Ø­ÙØ¸Ø© Ø¬Ø¯ÙŠØ¯Ø©
  Future<void> addWalletTransaction(String userId, String type, double amount, String description) async {
    final db = await database;
    await db.insert('wallet_transactions', {
      'user_id': userId,
      'type': type,
      'amount': amount,
      'description': description,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  //  Parcels â€” Ø§Ù„Ø·Ø±ÙˆØ¯
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  /// Ø­ÙØ¸ Ø·Ù„Ø¨ Ø·Ø±Ø¯ Ø¬Ø¯ÙŠØ¯
  Future<String> saveParcel({
    required String userId,
    required String pickupAddress,
    required String deliveryAddress,
    required String description,
    required double weight,
    required double price,
  }) async {
    final db = await database;
    final id = 'PCL-${DateTime.now().millisecondsSinceEpoch}';
    await db.insert('parcels', {
      'id': id,
      'user_id': userId,
      'pickup_address': pickupAddress,
      'delivery_address': deliveryAddress,
      'description': description,
      'weight': weight,
      'price': price,
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
    });
    return id;
  }

  /// Ø¬Ù„Ø¨ Ø·Ø±ÙˆØ¯ Ø§Ù„Ù…Ø³ØªØ®Ø¯Ù…
  Future<List<Map<String, dynamic>>> getUserParcels(String userId) async {
    final db = await database;
    return await db.query('parcels', where: 'user_id = ?', whereArgs: [userId], orderBy: 'created_at DESC');
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  //  Driver Orders â€” Ø·Ù„Ø¨Ø§Øª Ø§Ù„Ø³Ø§Ø¦Ù‚
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  /// Ø¬Ù„Ø¨ Ø§Ù„Ø·Ù„Ø¨Ø§Øª Ø§Ù„Ù…ØªØ§Ø­Ø© (pending) Ù„Ø£ÙŠ Ø³Ø§Ø¦Ù‚
  Future<List<Order>> getPendingOrders() async {
    final db = await database;
    final rows = await db.query(
      'orders',
      where: "(status = 'pending' OR status = 'preparing') AND id NOT LIKE 'analytics_ord_%' AND id NOT LIKE 'ord_00%'",
      orderBy: 'created_at DESC',
      limit: 20
    );
    return rows.map((r) => Order(
      id: r['id'] as String,
      userId: r['user_id'] as String,
      restaurantId: r['restaurant_id'] as String,
      items: const [],
      totalAmount: r['total_amount'] as double,
      status: r['status'] as String,
      createdAt: DateTime.parse(r['created_at'] as String),
    )).toList();
  }

  /// ØªØ­Ø¯ÙŠØ« Ø­Ø§Ù„Ø©
  // â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• 
  //  Loyalty Points Redemption â€” ØªØ­ÙˆÙŠÙ„ Ø§Ù„Ù†Ù‚Ø§Ø·
  // â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• 

  /// ØªØ­ÙˆÙŠÙ„ Ù†Ù‚Ø§Ø· Ø§Ù„ÙˆÙ„Ø§Ø¡ Ø¥Ù„Ù‰ Ø±ØµÙŠØ¯ Ù…Ø­Ù Ø¸Ø© (100 Ù†Ù‚Ø·Ø© = 10 Ø¬.Ø³)
  Future<bool> redeemLoyaltyPoints(String userId, int points) async {
    final user = await getUserById(userId);
    if (user == null || user.loyaltyPoints < points) return false;
    final earned = (points / 100) * 10;
    await updateLoyaltyPoints(userId, user.loyaltyPoints - points);
    await updateWalletBalance(userId, user.walletBalance + earned);
    await addWalletTransaction(userId, 'credit', earned, 'ØªØ­ÙˆÙŠÙ„ $points Ù†Ù‚Ø·Ø© ÙˆÙ„Ø§Ø¡');
    return true;
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  //  Saved Cards â€” Ø§Ù„Ø¨Ø·Ø§Ù‚Ø§Øª Ø§Ù„Ù…Ø­ÙÙˆØ¸Ø©
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  /// Ø¬Ù„Ø¨ Ø¨Ø·Ø§Ù‚Ø§Øª Ø§Ù„Ù…Ø³ØªØ®Ø¯Ù… Ø§Ù„Ù…Ø­ÙÙˆØ¸Ø©
  Future<List<Map<String, dynamic>>> getSavedCards(String userId) async {
    try {
      final db = await database;
      return await db.query('saved_cards', where: 'user_id = ?', whereArgs: [userId], orderBy: 'is_default DESC, created_at ASC');
    } catch (_) { return []; }
  }

  /// Ø¥Ø¶Ø§ÙØ© Ø¨Ø·Ø§Ù‚Ø© Ø¬Ø¯ÙŠØ¯Ø©
  Future<int> addSavedCard({
    required String userId,
    required String cardHolder,
    required String cardNumberMasked,
    required String expiryMonth,
    required String expiryYear,
    required String cardType,
    bool isDefault = false,
  }) async {
    final db = await database;
    if (isDefault) {
      // Remove default from existing cards
      await db.update('saved_cards', {'is_default': 0}, where: 'user_id = ?', whereArgs: [userId]);
    }
    return await db.insert('saved_cards', {
      'user_id': userId,
      'card_holder': cardHolder,
      'card_number_masked': cardNumberMasked,
      'expiry_month': expiryMonth,
      'expiry_year': expiryYear,
      'card_type': cardType,
      'is_default': isDefault ? 1 : 0,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Ø­Ø°Ù Ø¨Ø·Ø§Ù‚Ø©
  Future<void> deleteSavedCard(int cardId) async {
    final db = await database;
    await db.delete('saved_cards', where: 'id = ?', whereArgs: [cardId]);
  }

  /// ØªØ¹ÙŠÙŠÙ† Ø¨Ø·Ø§Ù‚Ø© ÙƒØ§ÙØªØ±Ø§Ø¶ÙŠØ©
  Future<void> setDefaultCard(int cardId, String userId) async {
    final db = await database;
    await db.update('saved_cards', {'is_default': 0}, where: 'user_id = ?', whereArgs: [userId]);
    await db.update('saved_cards', {'is_default': 1}, where: 'id = ?', whereArgs: [cardId]);
  }

  /// Ø¬Ù„Ø¨ Ø§Ù„Ø¨Ø·Ø§Ù‚Ø© Ø§Ù„Ø§ÙØªØ±Ø§Ø¶ÙŠØ©
  Future<Map<String, dynamic>?> getDefaultCard(String userId) async {
    try {
      final db = await database;
      final rows = await db.query('saved_cards', where: 'user_id = ? AND is_default = 1', whereArgs: [userId], limit: 1);
      return rows.isNotEmpty ? rows.first : null;
    } catch (_) { return null; }
  }

  // Admin Controls

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    try {
      final db = await database;
      await db.update('orders', {'status': newStatus}, where: 'id = ?', whereArgs: [orderId]);
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> deleteOrder(String orderId) async {
    try {
      final db = await database;
      await db.delete('orders', where: 'id = ?', whereArgs: [orderId]);
      await db.delete('chats', where: 'order_id = ?', whereArgs: [orderId]);
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> updateUserRole(String userId, String newRole) async {
    try {
      final db = await database;
      await db.update('users', {'role': newRole}, where: 'id = ?', whereArgs: [userId]);
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> deleteUser(String userId) async {
    try {
      final db = await database;
      await db.delete('users', where: 'id = ?', whereArgs: [userId]);
      await db.delete('user_profile', where: 'uid = ?', whereArgs: [userId]);
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> deleteAllOrders() async {
    try {
      final db = await database;
      await db.delete('orders');
      await db.delete('chats');
    } catch (e) {
      debugPrint(e.toString());
    }
  }
}

