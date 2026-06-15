# 🚚 Wassel (وصّل) — Mahmoud Delivery App

<div align="center">

<img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" />
<img src="https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white" />
<img src="https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" />
<img src="https://img.shields.io/badge/SQLite-003B57?style=for-the-badge&logo=sqlite&logoColor=white" />
<img src="https://img.shields.io/badge/Google_Maps-4285F4?style=for-the-badge&logo=googlemaps&logoColor=white" />

</div>

---

**وصّل (Wassel)** هو تطبيق توصيل ذكي متكامل مبني باستخدام إطار العمل **Flutter**، ويتميز بواجهات مستخدم عصرية وميزات متقدمة تشمل خوارزميات تحسين المسارات، شات بوت مدعوم بالذكاء الاصطناعي، ومحفظة رقمية آمنة، بالإضافة إلى دعم كامل للغتين العربية والإنجليزية (RTL/LTR).

---

## ✨ المميزات المتقدمة (Advanced Features)

### 🤖 1. الشات بوت الذكي (AI Chatbot Screen)
* شات بوت تفاعلي متكامل لمساعدة المستخدمين في تتبع الطلبات أو الاستفسار عن المتاجر والمنتجات.
* واجهة محادثة سلسة مبنية لدعم لغة الحوار الطبيعي.

### 📍 2. خوارزميات تحسين المسارات (Route Optimization & Algorithm Comparison)
* خوارزمية ذكية مخصصة للسائقين لتحديد أفضل مسار لتوصيل عدة طلبات لتقليل الوقت والمسافة.
* شاشة **مقارنة الخوارزميات (Algorithm Comparison)** لمقارنة كفاءة خوارزميات تحديد المسار البرمجية.

### 💼 3. لوحات تحكم متعددة الأدوار (Multi-Role Dashboards)
* **لوحة تحكم المستخدم (User App)**: لتصفح المتاجر، المطاعم، الصيدليات، وإجراء الطلبات.
* **لوحة تحكم السائق (Driver Dashboard)**: لإدارة الطلبات النشطة، استلام طلبات التوصيل، ورؤية مسار العميل عبر الخريطة.
* **لوحة تحكم المسؤول (Admin Dashboard)**: لإدارة المتاجر، السائقين، والتحليلات العامة للتطبيق.

### 💳 4. المحفظة الرقمية الآمنة (Secure Digital Wallet)
* محفظة مدمجة داخل التطبيق لدفع قيمة الطلبات، تحويل الأموال، شحن الرصيد، والاطلاع على سجل المعاملات المالية.
* واجهات تفاعلية تدعم العمليات المالية المحلية بأعلى معايير الأمان.

### 📞 5. الاتصال الداخلي والمحادثة (In-App Call & Chat)
* إمكانية الاتصال المباشر بين العميل والسائق داخل التطبيق لتنسيق التوصيل.
* نظام محادثة نصية فورية لتسهيل التواصل.

### 📦 6. إرسال الطرود (Send & Track Parcels)
* ميزة إرسال الطرود الخاصة من موقع إلى آخر مع تحديد تفاصيل الطرد وتتبع السائق لحظة بلحظة على الخريطة.

### 📊 7. دراسة سهولة الاستخدام (SUS Usability Study Screen)
* شاشة مخصصة لقياس مدى سهولة استخدام التطبيق بواسطة معيار **System Usability Scale (SUS)** لجمع التقييمات وتحليلها لتحسين واجهات المستخدم.

---

## 📂 هيكلية المجلدات الرئيسية (Project Structure)

```text
lib/
├── core/             # المكونات الأساسية وتنسيق الألوان
├── models/           # نماذج البيانات (Product, Order, Driver, Transaction...)
├── screens/          # شاشات التطبيق (+30 شاشة متكاملة)
│   ├── admin/        # شاشات إدارة النظام والمسؤولين
│   ├── ai_chatbot_screen.dart             # شات بوت الذكاء الاصطناعي
│   ├── route_optimization_screen.dart     # خريطة تحسين المسارات للسائقين
│   ├── wallet_screen.dart                 # المحفظة المالية الرقمية
│   └── home_screen.dart                   # الصفحة الرئيسية للتطبيق
├── services/         # الخدمات البرمجية (Firebase, SQLite, Notifications)
└── widgets/          # الـ Widgets القابلة لإعادة الاستخدام
```

---

## 🛠️ التقنيات المستخدمة (Tech Stack)

* **UI/UX**: Flutter Material Design 3.
* **State Management**: Provider.
* **Database**: SQLite (sqflite) للتخزين المحلي + SharedPreferences للتفضيلات.
* **Backend**: Firebase Core, Firebase Auth, Firebase Messaging (Notifications).
* **Maps & Location**: flutter_map & latlong2 للخرائط وتحديد الإحداثيات بدون الحاجة لـ Google Maps SDK المدفوعة.
* **Security**: flutter_secure_storage لحماية بيانات تسجيل الدخول الحساسة والمحفظة.

---

## ⚙️ كيفية البدء والتشغيل (Setup)

1. **تحميل المشروع**:
   ```bash
   git clone https://github.com/mahamoud199/Mahmoud-Delivery-App.git
   cd Mahmoud-Delivery-App
   ```

2. **تحميل المكتبات**:
   ```bash
   flutter pub get
   ```

3. **تشغيل التطبيق**:
   ```bash
   flutter run
   ```

---

## ✍️ المطور
تطوير وإعداد: **محمود محمد محمد سعيد**
* طالب تقنية معلومات وشغوف بهندسة الشبكات وتطوير البرمجيات.
* **GitHub**: [@mahamoud199](https://github.com/mahamoud199)
