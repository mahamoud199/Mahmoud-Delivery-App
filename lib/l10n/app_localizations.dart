import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppLocalizations {
  final Locale locale;
  late Map<String, String> _localizedStrings;

  AppLocalizations(this.locale);

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  Future<bool> load() async {
    try {
      final jsonString = await rootBundle.loadString('assets/i18n/${locale.languageCode}.json');
      final jsonMap = json.decode(jsonString) as Map<String, dynamic>;
      _localizedStrings = jsonMap.cast<String, String>();
      return true;
    } catch (e) {
      debugPrint('Localization load error: $e');
      return false;
    }
  }

  String translate(String key) {
    return _localizedStrings[key] ?? key;
  }

  String get appTitle => translate('app_title');
  String get appSubtitle => translate('app_subtitle');
  String get home => translate('home');
  String get categories => translate('categories');
  String get myOrders => translate('my_orders');
  String get offers => translate('offers');
  String get profile => translate('profile');
  String get deliverTo => translate('deliver_to');
  String get searchPlaceholder => translate('search_placeholder');
  String get discount50 => translate('discount_50');
  String get firstOrderDiscount => translate('first_order_discount');
  String get categoriesSection => translate('categories_section');
  String get viewAll => translate('view_all');
  String get mostPopular => translate('most_popular');
  String get restaurants => translate('restaurants');
  String get groceries => translate('groceries');
  String get pharmacy => translate('pharmacy');
  String get sweets => translate('sweets');
  String get beverages => translate('beverages');
  String get meat => translate('meat');
  String get vegetables => translate('vegetables');
  String get bakery => translate('bakery');
  String get parcels => translate('parcels');
  String get fastFood => translate('fast_food');
  String get rating => translate('rating');
  String get deliveryTime => translate('delivery_time');
  String get deliveryFee => translate('delivery_fee');
  String get minimumOrder => translate('minimum_order');
  String get menu => translate('menu');
  String get productDetails => translate('product_details');
  String get addToCart => translate('add_to_cart');
  String get viewCart => translate('view_cart');
  String get cart => translate('cart');
  String get subtotal => translate('subtotal');
  String get deliveryCharges => translate('delivery_charges');
  String get discount => translate('discount');
  String get total => translate('total');
  String get continueOrder => translate('continue_order');
  String get checkout => translate('checkout');
  String get deliveryAddress => translate('delivery_address');
  String get selectAddress => translate('select_address');
  String get savedAddresses => translate('saved_addresses');
  String get addNewAddress => translate('add_new_address');
  String get paymentMethod => translate('payment_method');
  String get cashOnDelivery => translate('cash_on_delivery');
  String get creditCard => translate('credit_card');
  String get applePay => translate('apple_pay');
  String get confirmOrder => translate('confirm_order');
  String get orderTracking => translate('order_tracking');
  String get orderNumber => translate('order_number');
  String get orderReceived => translate('order_received');
  String get preparingOrder => translate('preparing_order');
  String get outForDelivery => translate('out_for_delivery');
  String get delivered => translate('delivered');
  String get deliveryPerson => translate('delivery_person');
  String get call => translate('call');
  String get message => translate('message');
  String get orderHistory => translate('order_history');
  String get orderDetails => translate('order_details');
  String get reorder => translate('reorder');
  String get notifications => translate('notifications');
  String get personalInfo => translate('personal_info');
  String get savedAddressesMenu => translate('saved_addresses_menu');
  String get paymentMethods => translate('payment_methods');
  String get favorites => translate('favorites');
  String get settings => translate('settings');
  String get helpSupport => translate('help_support');
  String get logout => translate('logout');
  String get login => translate('login');
  String get signup => translate('signup');
  String get email => translate('email');
  String get password => translate('password');
  String get confirmPassword => translate('confirm_password');
  String get fullName => translate('full_name');
  String get forgotPassword => translate('forgot_password');
  String get signUp => translate('sign_up');
  String get alreadyHaveAccount => translate('already_have_account');
  String get dontHaveAccount => translate('dont_have_account');
  String get parcelDelivery => translate('parcel_delivery');
  String get sendParcel => translate('send_parcel');
  String get pickupLocation => translate('pickup_location');
  String get deliveryLocation => translate('delivery_location');
  String get parcelDetails => translate('parcel_details');
  String get parcelWeight => translate('parcel_weight');
  String get parcelDescription => translate('parcel_description');
  String get parcelValue => translate('parcel_value');
  String get estimatedDelivery => translate('estimated_delivery');
  String get trackParcel => translate('track_parcel');
  String get homeAddress => translate('home_address');
  String get workAddress => translate('work_address');
  String get mostOrdered => translate('most_ordered');
  String get closest => translate('closest');
  String get highestRated => translate('highest_rated');
  String get fastestDelivery => translate('fastest_delivery');
  String get exclusiveOffers => translate('exclusive_offers');
  String get quantity => translate('quantity');
  String get remove => translate('remove');
  String get update => translate('update');
  String get language => translate('language');
  String get english => translate('english');
  String get arabic => translate('arabic');
  String get darkMode => translate('dark_mode');
  String get lightMode => translate('light_mode');
}

class AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'ar'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    final localizations = AppLocalizations(locale);
    await localizations.load();
    return localizations;
  }

  @override
  bool shouldReload(AppLocalizationsDelegate old) => false;
}
