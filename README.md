# Splyzo Supplier App (Flutter)

Supplier (dukaan wala) ke liye app: splash, login OTP, dashboard,
orders, products, bulk quotes, expert service bookings, earnings aur
shop profile. Full responsive (phone + tablet, tablet par side rail).
UI Hindi / simple English mein hai.

Design: Navy `#0B2E5F`, Orange `#FF7A00`, white cards, rounded corners —
customer app jaisa hi design system.

## Features

- **Dashboard**: aaj ke orders, new orders, pending quotes, low-stock
  alert, aaj ki kamai + total kamai, bada **Dukaan OPEN/CLOSED toggle**,
  paas ke customer orders doori (km) aur delivery badge ke saath.
- **Orders**: har order par customer ki doori, delivery type badge
  (**Express 30 min / Standard / Scheduled date**), items pack-size
  variant ke saath (jaise Cement 50kg bag × 2). Flow:
  **Accept → Packed → Delivery ke liye Bhejo → Delivered**, aur Reject.
  Out-for-delivery par **"Location Bhejo"** button — dabane par progress
  % badhta hai, ETA ghatta hai, aur backend ko location bhejna try hota
  hai (snackbar se confirm).
- **Products**: real photo thumbnail, MRP / discount price (% OFF badge),
  stock, delivery time, aur **pack-size variants** (25kg/50kg, 1L/4L)
  har variant ke apne price/stock ke saath. Add/Edit form mein photo URL
  daalte hi preview dikhta hai; photo fail ho to icon aa jata hai.
- **Bulk Quotes**: customer ki bulk request list, price + note ke saath
  reply.
- **Expert Services**: plumber / electrician / painter / carpenter
  bookings ki list — Confirm, Complete, Cancel.
- **Earnings**: aaj ki kamai, total kamai, active pipeline, delivered
  orders ki list.

Backend band ho ya koi API fail ho (jaise services par 403) to app
**demo data** par poori chalti hai — Sharma Traders, Lal Bazar.

## Subah demo check karne ke steps (Mohd ke liye)

1. Terminal kholo aur app folder mein jao:
   ```bash
   cd supplier_app
   flutter pub get
   flutter run
   ```
   (Phone/emulator connected na ho to browser mein dekhne ke liye:
   `flutter run -d chrome`)
2. **Demo login**: koi bhi 10-digit mobile number daalo, phir OTP mein
   **123456** (koi bhi 6-digit OTP chalega). Backend band ho tab bhi
   login ho jayega, app demo data par chalegi.
3. Ye cheezein ek-ek karke check karo:
   - **Dashboard**: upar bada green "Dukaan OPEN hai" toggle band/chalu
     karke dekho. "Aaj ke orders", "Low stock alert" (paint + tiles),
     "Aaj ki kamai ₹3,600" aur paas ke orders doori ke saath dikhne
     chahiye.
   - **Orders tab**: Express (30 min) badge wala naya order **Accept**
     karo, phir **Packed**, phir **Delivery ke liye Bhejo**. Jo order
     pehle se out-for-delivery hai us par **"Location Bhejo"** dabao —
     progress % badhega, ETA ghatega, neeche message aayega. Phir
     **Delivered** karo. Ek order **Reject** karke bhi dekho.
   - **Products tab**: cement/paint par variants (25kg/50kg, 1L/4L/20L),
     discount price aur photo dekho. **Add Product** dabakar naya product
     banao — photo URL daalo (preview dikhega), 2 variant jodo, save karo.
     Kisi product ko edit karke price/stock badlo.
   - **Quotes tab**: pending quote par **Price ke saath Reply** karo.
   - **Services tab**: Plumber booking **Confirm** karo, Electrician ko
     **Kaam Complete** karo.
   - **Profile tab**: dukaan open/closed toggle, shop details edit,
     Earnings screen (aaj + total kamai).

## Backend connect karna

API base URL `--dart-define=API_BASE_URL` se milta hai (default Android
emulator ke liye `http://10.0.2.2:4000/api/v1` hai — emulator ke andar
`10.0.2.2` matlab aapke computer ka localhost):

```bash
# Android emulator + local backend (port 4000):
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api/v1

# Real phone (computer aur phone same Wi-Fi par, computer ka IP daalo):
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:4000/api/v1

# Production:
flutter run --dart-define=API_BASE_URL=https://your-api.example.com/api/v1
```

API contract (base `/api/v1`, response `{success, data}`):

- `GET /supplier/dashboard`, `GET /orders`,
  `PATCH /orders/:id/status`, `PATCH /orders/:id/location`
- `GET /quotes`, `PATCH /quotes/:id/respond` `{price, message}`
- `GET /services/bookings` (supplier ko 403 mile to demo list dikhti hai)
- `GET/POST/PATCH/DELETE /supplier/products`
  (name, brand, categoryId, price, mrp, discountPrice, deliveryMinutes,
  unit, stock, description, imageUrl, variants)
- Dukaan open/closed: `PATCH /supplier/store`, fail ho to `PATCH /me`,
  dono fail hon to sirf local (demo) badalta hai.

Har API call try/catch demo fallback ke saath hai, isliye backend band
ho tab bhi poora flow test ho sakta hai.

## Test

```bash
flutter analyze --no-fatal-infos
flutter test
flutter build web --release
```
