# Splyzo Supplier App (Flutter) — v1.0.2+3

Supplier (dukaan wala) ke liye app: splash, login OTP, dashboard,
orders, products, bulk quotes, expert service bookings, earnings aur
shop profile. Full responsive (320dp chhota phone se tablet tak,
tablet par side rail). UI Hindi / simple English mein hai.

**Design: Fresh Green** (customer app jaisa hi) — primary `#1E9E4A`,
gradient `#147A38 → #4CC96F`, orange accent `#FF7A00`, cream
background `#F6FBF3`, safed cards. Sirf splash/login par logo ke
peeche logo ka navy `#062158` hai taaki logo match kare. Orange
**SUPPLIER APP** badge se supplier app ki pehchan banti hai.

## Phone se computer backend jodna (same Wi-Fi) — sabse zaroori

1. Computer aur phone ko **same Wi-Fi** par rakho.
2. Computer par backend chalu karo:
   ```bash
   cd backend
   npm start          # port 4000 par chalega
   ```
3. Computer ka IP nikalo:
   - Windows: `ipconfig` → IPv4 Address (jaise `192.168.1.10`)
   - Mac/Linux: `ifconfig` ya `ip addr` → `192.168.x.x` wala address
4. Phone par supplier app kholo → login screen par
   **"Backend Server Setting (computer ka IP)"** dabao → sirf IP daalo
   (jaise `192.168.1.10`) → **Test Connection** → **Save Karo**.
   Port `4000` aur `/api/v1` app khud jod degi. Address phone par
   save rehta hai, dobara daalna nahi padega.
   (Profile tab mein bhi yahi setting hai, aur DEMO MODE banner par
   tap karne se bhi khulti hai.)
5. **Demo login:** mobile `9811111111`, OTP `123456`.
   Login ke baad live orders/products/quotes aa jayenge aur DEMO MODE
   banner hat jayega.

Backend connect na ho to app **DEMO MODE** mein chalti hai — upar
orange banner saaf dikhta hai, demo data asli jaisa nahi dikhta.
Demo OTP bhi sirf `123456` hai; galat OTP par error aayega.

> Note: phone se `http://192.168.x.x:4000` jodne ke liye Android
> manifest mein `usesCleartextTraffic` on hai. Production mein
> backend https par hoga, tab ye zaroori nahi rahega.

### Developer ke liye: --dart-define

```bash
# Android emulator + local backend (default bhi yahi hai):
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api/v1

# Real phone, same Wi-Fi (computer ka IP):
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:4000/api/v1
```

App ke andar save kiya gaya IP, `--dart-define` se upar rehta hai.

## Features (backend se jude hue)

- **Login OTP**: `POST /auth/request-otp` + `/auth/verify-otp`
  (role `supplier`). Backend galat OTP bole to error dikhta hai,
  chhup kar demo login nahi hota.
- **Dashboard**: `GET /supplier/dashboard` — dukaan, rating, earnings,
  pending quotes, low stock. Neeche kheenchne (pull-to-refresh) se
  data refresh hota hai; live mode mein har 30 second mein auto-refresh.
- **Orders**: `GET /orders` (sirf apni dukaan ke), doori dukaan se
  customer ke coordinates se banti hai. Flow:
  **Accept (CONFIRMED) → Packed (PACKED) → Delivery ke liye Bhejo
  (OUT_FOR_DELIVERY) → Delivered (DELIVERED)**, aur Reject
  (CANCELLED) — sab `PATCH /orders/:id/status` se backend par save.
  Live mode mein backend mana kare to status wapas purana ho jata hai.
- **Live location (asli GPS)**: order out-for-delivery ho to
  **"Location Bhejo"** phone ki asli GPS location maangta hai
  (permission ke saath, native Android channel — customer app wala hi
  tareeka, koi extra plugin nahi) aur
  `PATCH /orders/:id/location {latitude, longitude, etaMinutes}`
  se backend bhejta hai; customer ke tracking map par wahi dikhta hai.
  **"Live Location Chalu Karo"** dabane par har 20 second mein
  location jaati rehti hai, deliver/cancel par khud band.
  GPS permission na mile to demo coordinates jate hain aur message
  mein saaf likha aata hai ki demo location gayi.
- **Products**: list `GET /products?supplierId=<apni id>` se
  (backend mein `GET /supplier/products` hai hi nahi), add/edit/delete
  `POST/PATCH/DELETE /supplier/products`, stock on/off bhi wahi se.
  Category ka naam backend `categoryId` mein khud badal jata hai
  (`GET /categories` se). Pack-size variants, MRP/discount, photo URL
  preview form mein hai.
- **Bulk Quotes**: `GET /quotes`, reply
  `PATCH /quotes/:id/respond {price, message}`.
- **Expert Services**: bookings ki list + Confirm/Complete/Cancel UI
  ready hai, lekin **backend abhi supplier ko access nahi deta**
  (`GET /services/bookings` par 403, status change admin-only).
  Isliye ye list demo hai aur screen par saaf note dikhta hai.
  Backend mein access khulte hi ye apne aap live ho jayegi.
- **Earnings**: aaj ki + total kamai, delivered orders ki list.

## Backend ki abhi ki kamiyan (app taraf se ready, backend banna baaki)

1. **Service bookings**: supplier ko 403 (upar dekho).
2. **Dukaan OPEN/CLOSED toggle**: backend mein save karne ka endpoint
   nahi hai (`PATCH /supplier/store` = 404). Toggle app mein badalta
   hai, message mein `(demo)` likha aata hai. Endpoint bante hi live.
3. **Product photo + variants**: backend `POST/PATCH /supplier/products`
   mein `imageUrl` aur `variants` save nahi karta (photo khaali kar
   deta hai). App bhejti hai aur local photo/variants rakhti hai;
   backend fix hote hi sab jagah dikhenge.
4. **Shop details edit** (naam/area/phone): abhi sirf app ke andar
   badalta hai, backend endpoint nahi hai.

## Demo check karne ke steps

1. Upar wale tareeke se backend jodo, ya bina backend ke
   **"Demo dashboard dekho"** dabao (DEMO MODE banner dikhega).
2. Dashboard par dukaan OPEN/CLOSED toggle, aaj ke orders, low-stock
   alert, kamai aur paas ke orders doori ke saath dekho.
3. Orders tab: order **Accept → Packed → Delivery ke liye Bhejo** karo,
   phir **Location Bhejo** (GPS permission do) aur **Live Location
   Chalu Karo** try karo, phir **Delivered**. Ek order **Reject** bhi.
4. Products tab: **Add Product** se naya product banao, kisi ka
   stock on/off karo, edit karke price badlo.
5. Quotes tab: pending quote par price ke saath reply karo.
6. Services tab: demo note ke saath bookings confirm/complete karo.
7. Profile tab: **Backend Server Setting** mein IP badal kar test karo.

## Tests

```bash
flutter analyze   # 0 errors (sirf material.dart deprecation info)
flutter test      # responsive 320/360/412/800dp + model/theme/API tests
```
