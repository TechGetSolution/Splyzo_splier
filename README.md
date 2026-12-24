# Splyzo Supplier App (Flutter)

Supplier ke liye app: splash, login OTP, dashboard stats, orders
(accept / status change), products (add / edit / stock toggle), bulk quote
requests (reply), earnings aur shop profile. Full responsive
(phone + tablet, tablet par side rail).

Design: Navy `#0B2E5F`, Orange `#FF7A00`, white cards, rounded corners —
customer app jaisa hi design system.

## Run kaise karein

Pehle Flutter SDK install karein: https://docs.flutter.dev/get-started/install

```bash
cd supplier_app
# Agar android/ios/web folders nahi hain (pehli baar), platform folders banao:
flutter create --platforms=android,ios,web --project-name splyzo_supplier .
flutter pub get
flutter run
```

Note: `flutter create .` ke baad `pubspec.yaml` check kar lein ki `http`
dependency maujood hai (agar overwrite ho jaye to wapas add kar dein).

## Backend connect karna

API base URL `--dart-define` se milta hai (default Android emulator ke liye
`http://10.0.2.2:4000/api/v1` hai):

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api/v1
# Real device / production:
flutter run --dart-define=API_BASE_URL=https://your-api.example.com/api/v1
```

API contract: `../docs/MASTER_PLAN.md` (base `/api/v1`).
Backend band ho ya API fail ho to app automatic demo data par chalti hai
(Sharma Traders, Lal Bazar, cement ₹360/bag, bricks ₹7, steel ₹52/kg),
taaki pura flow test ho sake.

## Demo OTP

Demo mode mein koi bhi 6-digit OTP chalega, example: **123456**.
Real SMS OTP ke liye backend mein MSG91/Twilio jaisa provider lagega.
