# 📱 تطبيق إدارة سنتر الدروس

## 🚀 خطوات التشغيل

---

## الخطوة 1: تثبيت Flutter

1. اذهب لـ https://flutter.dev/docs/get-started/install
2. حمّل Flutter SDK لـ Windows
3. فك الضغط في `C:\flutter`
4. أضف `C:\flutter\bin` لـ PATH في متغيرات البيئة
5. افتح CMD وتأكد: `flutter doctor`

---

## الخطوة 2: إنشاء مشروع Firebase

1. اذهب لـ https://console.firebase.google.com
2. أنشئ مشروع جديد (مثلاً: `center-app`)
3. فعّل **Authentication** → Email/Password
4. فعّل **Cloud Firestore** → ابدأ في وضع الاختبار

### إضافة تطبيق Android:
1. في Firebase Console → إعدادات المشروع → أضف تطبيق Android
2. Package name: `com.center.app`
3. حمّل ملف `google-services.json`
4. ضعه في: `android/app/google-services.json`

### تحديث firebase_options.dart:
افتح `lib/firebase_options.dart` وحدّث القيم من `google-services.json`:
```dart
static const FirebaseOptions android = FirebaseOptions(
  apiKey: 'AIza....',           // من google-services.json → api_key
  appId: '1:123...',            // من google-services.json → mobilesdk_app_id
  messagingSenderId: '123...',  // من google-services.json → project_number
  projectId: 'center-app',     // من google-services.json → project_id
  storageBucket: 'center-app.appspot.com',
);
```

---

## الخطوة 3: إنشاء حساب الأدمن

1. في Firebase Console → Authentication → Users → Add User
2. أدخل إيميل وكلمة مرور الأدمن
3. انسخ الـ UID بتاعه
4. في Firestore → أنشئ collection `users` → document بنفس الـ UID:
```json
{
  "name": "اسمك هنا",
  "email": "your@email.com",
  "role": "admin"
}
```

---

## الخطوة 4: رفع Firestore Rules

في Firebase Console → Firestore → Rules، انسخ محتوى `firestore.rules` والصقه.

---

## الخطوة 5: تشغيل التطبيق

```bash
# في مجلد المشروع
flutter pub get
flutter run
```

---

## 🏗️ هيكل المشروع

```
lib/
├── main.dart                    # نقطة البداية
├── firebase_options.dart        # ⚠️ عدّلها بقيمك
├── models/
│   └── models.dart              # Student, Group, AppUser, Payment, Attendance
├── services/
│   ├── auth_service.dart        # تسجيل دخول / إدارة المستخدمين
│   ├── student_service.dart     # CRUD الطلبة والمجموعات
│   └── data_services.dart      # الحضور والمدفوعات
├── screens/
│   ├── auth/login_screen.dart
│   ├── home/
│   │   ├── home_screen.dart     # Bottom Navigation
│   │   └── dashboard_screen.dart
│   ├── students/
│   │   ├── students_screen.dart
│   │   ├── student_detail_screen.dart
│   │   └── add_edit_student_screen.dart
│   ├── attendance/attendance_screen.dart  # QR Scanner
│   ├── payments/payments_screen.dart
│   ├── reports/reports_screen.dart
│   └── settings/settings_screen.dart
├── widgets/common_widgets.dart  # Widgets مشتركة
└── utils/app_theme.dart         # ألوان وثيم التطبيق
```

---

## ✨ المميزات

| الميزة | التفاصيل |
|--------|----------|
| 🔐 تسجيل دخول | أدمن + مساعدون بصلاحيات مختلفة |
| 👥 إدارة الطلبة | إضافة / تعديل / حذف + QR لكل طالب |
| 📷 سكان QR | كاميرا بتسجل الحضور + بتظهر حالة الدفع |
| 💰 الدفع الشهري | تتبع المدفوعات + إجمالي المحصل |
| 📊 التقارير | حضور + مدفوعات + نسب لكل طالب |
| 💬 واتساب | رسائل مباشرة للطالب أو ولي الأمر |
| ☁️ Cloud | Firestore - داتا مشتركة بين كل الأجهزة |

---

## 📱 صلاحيات المستخدمين

| الصلاحية | أدمن | مساعد |
|----------|------|-------|
| إضافة طالب | ✅ | ✅ |
| حذف طالب | ✅ | ✅ |
| تعديل طالب | ✅ | ✅ |
| سكان QR | ✅ | ✅ |
| تسجيل دفع | ✅ | ✅ |
| التقارير | ✅ | ✅ |
| إضافة مساعد | ✅ | ❌ |
| حذف مساعد | ✅ | ❌ |

---

## 🐛 مشاكل شائعة

**مشكلة: `google-services.json` مش موجود**
→ حمّله من Firebase Console وضعه في `android/app/`

**مشكلة: خطأ Camera Permission**
→ تأكد إن الـ AndroidManifest فيه `CAMERA` permission

**مشكلة: Firestore Permission Denied**
→ تأكد إنك رفعت الـ security rules الصح

---

## 📞 هيكل Firestore

```
users/          {uid} → name, email, role
students/       {id}  → name, phone, parentPhone, groupId, groupName, registrationDate, monthlyFee
groups/         {id}  → name, description
attendance/     {id}  → studentId, studentName, date, dateStr, month, recordedBy, isPaid
payments/       {id}  → studentId, studentName, amount, paymentDate, month, recordedBy
```

---

## CI & المساهمة

- يشتغل فحص تنسيق الكود (`dart format`)، التحليل الثابت (`flutter analyze`) والاختبارات على كل Pull Request باستخدام GitHub Actions (`.github/workflows/flutter_ci.yml`).
- قبل فتح PR: شغّل `flutter pub get` و`dart format .` محلياً وتأكد من عمل الاختبارات.

لمزيد من التفاصيل عن كيفية المساهمة، راجع `CONTRIBUTING.md`.
