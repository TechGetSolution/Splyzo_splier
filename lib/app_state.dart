import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_service.dart';
import 'demo_data.dart';
import 'location_service.dart';
import 'models.dart';

/// Location bhejne ka result, taaki screen par saaf likha aaye ki
/// asli GPS gaya, demo coordinates gaye, ya sirf phone par hi raha.
enum LocationSendResult {
  liveGps, // asli phone GPS backend par gaya
  liveDemoCoords, // backend par gaya, lekin coordinates demo hain (GPS nahi mila)
  demoLocal, // backend band hai, sirf app ke andar progress badha
}

/// Live list ki kism — naya item kis tab par aaya hai.
enum LiveItemKind { order, quote, service }

/// Ek poll/refresh mein kitne naye item aaye. Shell isse sunkar
/// "Naya order aaya" wala chhota banner/snackbar dikhata hai.
class LiveArrival {
  final int orders;
  final int quotes;
  final int services;

  const LiveArrival({this.orders = 0, this.quotes = 0, this.services = 0});

  int get total => orders + quotes + services;

  /// Snackbar par jaane wala text, jaise "Naya order aaya" ya
  /// "2 naye order aaye • Nayi service booking aayi".
  String get message {
    final List<String> parts = <String>[
      if (orders == 1) 'Naya order aaya',
      if (orders > 1) '$orders naye order aaye',
      if (quotes == 1) 'Nayi bulk quote request aayi',
      if (quotes > 1) '$quotes nayi bulk quote requests aayi',
      if (services == 1) 'Nayi service booking aayi',
      if (services > 1) '$services nayi service bookings aayi',
    ];
    return parts.join(' • ');
  }

  /// "Dekho" dabane par kaunsa tab khule (order sabse pehle).
  LiveItemKind get firstKind => orders > 0
      ? LiveItemKind.order
      : quotes > 0
          ? LiveItemKind.quote
          : LiveItemKind.service;
}

/// Supplier app ka state. ChangeNotifier based, koi extra package nahi.
///
/// Demo data se shuru hota hai. Backend se data aate hi demo data hat
/// jata hai (khaali list aaye to khaali hi dikhegi, purana demo nahi).
/// Demo fallback sirf tab, jab backend band ho / connect na ho — aur
/// screen par upar DEMO MODE banner saaf dikhta hai.
class SupplierState extends ChangeNotifier {
  final ApiService api;
  final LocationService locationService = LocationService();

  SupplierState({ApiService? api}) : api = api ?? ApiService();
  final AppSettingsStore _settings = AppSettingsStore();

  List<SupplierProduct> products = demoSupplierProducts();
  List<SupplierOrder> orders = demoSupplierOrders();
  List<QuoteRequest> quotes = demoQuotes();
  List<ServiceBooking> serviceBookings = demoServiceBookings();

  String shopName = 'Sharma Traders';
  String ownerName = 'Sharma ji';
  String phone = '';
  String area = 'Lal Bazar';
  double rating = 4.6;
  double? shopDistanceKm;
  bool shopOpen = true;
  int _productCounter = 100;

  /// Dukaan ke coordinates (backend dashboard se) — order ki doori aur
  /// demo location inhi se banti hai.
  double? shopLat;
  double? shopLng;

  // Kaunsi list backend se live aayi hai.
  bool dashboardLive = false;
  bool ordersLive = false;
  bool productsLive = false;
  bool quotesLive = false;
  bool servicesLive = false;

  /// Backend connect hua hai ya nahi (koi bhi live data aaya).
  bool get backendConnected =>
      dashboardLive || ordersLive || productsLive || quotesLive;

  /// Screen par DEMO MODE banner dikhana hai ya nahi.
  bool get usingDemoData => !backendConnected;

  bool get isLoggedIn => api.token != null;

  // Backend dashboard se aaye numbers (null = local/demo se ginna hai).
  double? _remoteEarnings;
  double? _remoteTotalSales;
  int? _remotePendingQuotes;
  int? _remoteLowStock;

  // Live location sharing: jin orders ke liye har 20 second mein
  // location ja rahi hai.
  final Set<String> liveSharingOrderIds = <String>{};
  Timer? _liveTimer;

  // ---- Live list update (auto-refresh) ----
  // Login ke baad app khula ho to orders / bulk quotes / service
  // bookings har 10 second mein backend se khud refresh hoti hain.
  // Jo item pehli baar dikhe wo "naya" (unseen) mana jata hai: list
  // mein upar highlight + NAYA badge, tab par count badge, aur
  // snackbar. Item par tap karte hi (ya uspar action lete hi) naya
  // badge hat jata hai. Pehli live list baseline hai — login par
  // pehle se pade order "naye" nahi ginne jate.
  static const Duration livePollInterval = Duration(seconds: 10);

  final Set<String> _knownOrderIds = <String>{};
  final Set<String> _knownQuoteIds = <String>{};
  final Set<String> _knownServiceIds = <String>{};
  final Set<String> _unseenOrderIds = <String>{};
  final Set<String> _unseenQuoteIds = <String>{};
  final Set<String> _unseenServiceIds = <String>{};
  bool _ordersBaselineDone = false;
  bool _quotesBaselineDone = false;
  bool _servicesBaselineDone = false;

  final StreamController<LiveArrival> _arrivals =
      StreamController<LiveArrival>.broadcast();

  /// Naye item aane ki khabar (snackbar ke liye).
  Stream<LiveArrival> get liveArrivals => _arrivals.stream;

  Timer? _pollTimer;
  bool _pollingWanted = false;
  bool _appForeground = true;
  bool _liveFetchInFlight = false;
  int _pollFailures = 0;

  /// Agla poll kitni der mein: backend chal raha ho to 10 second,
  /// band ho (demo mode) to dheere — 30, phir 60 second — taaki
  /// battery/data bache, lekin backend wapas aate hi khud pakad le.
  Duration get nextPollDelay {
    if (_pollFailures <= 0) return livePollInterval;
    if (_pollFailures == 1) return const Duration(seconds: 30);
    return const Duration(seconds: 60);
  }

  bool get livePollingActive => _pollTimer != null;

  int get unseenOrdersCount => _unseenOrderIds.length;
  int get unseenQuotesCount => _unseenQuoteIds.length;
  int get unseenServicesCount => _unseenServiceIds.length;

  bool isNewOrder(String id) => _unseenOrderIds.contains(id);
  bool isNewQuote(String id) => _unseenQuoteIds.contains(id);
  bool isNewService(String id) => _unseenServiceIds.contains(id);

  /// Item dekh liya (card par tap) — naya badge hatao.
  void markOrderSeen(String id) {
    if (_unseenOrderIds.remove(id)) notifyListeners();
  }

  void markQuoteSeen(String id) {
    if (_unseenQuoteIds.remove(id)) notifyListeners();
  }

  void markServiceSeen(String id) {
    if (_unseenServiceIds.remove(id)) notifyListeners();
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    _pollTimer?.cancel();
    _arrivals.close();
    super.dispose();
  }

  /// App khulte hi: phone par save backend IP/URL lagao (ho to).
  Future<void> initSettings() async {
    final String? saved = await _settings.getString('api_base_url');
    if (saved != null && saved.isNotEmpty) {
      api.baseUrl = ApiService.normalizeBaseUrl(saved);
      notifyListeners();
    }
  }

  /// Backend ka naya address lagao, phone par save karo, aur test karo.
  /// Return: true = backend connect ho gaya.
  Future<bool> setBackendUrl(String input) async {
    api.baseUrl = ApiService.normalizeBaseUrl(input);
    await _settings.setString('api_base_url', api.baseUrl);
    notifyListeners();
    try {
      await api.healthCheck();
    } catch (_) {
      return false;
    }
    if (isLoggedIn) {
      _pollFailures = 0;
      await loadRemote();
      _schedulePoll();
    }
    return true;
  }

  Future<bool> testBackend() async {
    try {
      await api.healthCheck();
      return true;
    } catch (_) {
      return false;
    }
  }

  void logout() {
    api.token = null;
    api.supplierId = null;
    api.approvalStatus = null;
    stopAllLiveSharing();
    stopLiveUpdates();
    _knownOrderIds.clear();
    _knownQuoteIds.clear();
    _knownServiceIds.clear();
    _unseenOrderIds.clear();
    _unseenQuoteIds.clear();
    _unseenServiceIds.clear();
    _ordersBaselineDone = _quotesBaselineDone = _servicesBaselineDone = false;
    _pollFailures = 0;
    dashboardLive = ordersLive = productsLive = quotesLive = false;
    servicesLive = false;
    products = demoSupplierProducts();
    orders = demoSupplierOrders();
    quotes = demoQuotes();
    serviceBookings = demoServiceBookings();
    _remoteEarnings = _remoteTotalSales = null;
    _remotePendingQuotes = _remoteLowStock = null;
    notifyListeners();
  }

  /// Backend se saara data lao. Har call alag try/catch mein hai —
  /// ek endpoint fail ho (jaise services par 403) to baaki live rehta
  /// hai, sirf wahi hissa demo rehta hai aur uspar note dikhta hai.
  Future<void> loadRemote() async {
    if (!isLoggedIn) {
      // Login se pehle sirf ye pata karo backend zinda hai ya nahi.
      notifyListeners();
      return;
    }
    try {
      final Map<String, dynamic> dash = await api.fetchDashboard();
      _applyDashboard(dash);
      dashboardLive = true;
    } catch (_) {}
    int newOrders = 0;
    int newQuotes = 0;
    int newServices = 0;
    try {
      // Khaali list bhi asli hai — demo nahi dikhega.
      newOrders = _applyOrders(await api.fetchOrders());
    } catch (_) {}
    try {
      newQuotes = _applyQuotes(await api.fetchQuotes());
    } catch (_) {}
    try {
      products = await api.fetchProducts();
      productsLive = true;
    } catch (_) {}
    try {
      // Supplier ko yahan abhi backend 403 deta hai — tab demo bookings
      // rehti hain aur Services screen par saaf note dikhta hai.
      newServices = _applyServices(await api.fetchServiceBookings());
    } catch (_) {
      servicesLive = false;
    }
    notifyListeners();
    _emitArrival(newOrders, newQuotes, newServices);
  }

  // ---- Live polling ----

  /// Login ke baad shell ye chalu karta hai. Sirf orders/quotes/
  /// services poll hote hain (dashboard/products nahi), taaki data
  /// aur battery bache.
  void startLiveUpdates() {
    _pollingWanted = true;
    _schedulePoll();
  }

  void stopLiveUpdates() {
    _pollingWanted = false;
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  /// Screen band / app background mein jaye to timer band; wapas
  /// aane par turant ek poll (jo naya aaya ho wo turant dikhe),
  /// phir 10 second wala silsila.
  void setLiveForeground(bool foreground) {
    if (_appForeground == foreground) return;
    _appForeground = foreground;
    if (!foreground) {
      _pollTimer?.cancel();
      _pollTimer = null;
    } else if (_pollingWanted && isLoggedIn) {
      _pollNowAndSchedule();
    }
  }

  void _schedulePoll() {
    _pollTimer?.cancel();
    _pollTimer = null;
    if (!_pollingWanted || !_appForeground || !isLoggedIn) return;
    _pollTimer = Timer(nextPollDelay, _pollNowAndSchedule);
  }

  Future<void> _pollNowAndSchedule() async {
    _pollTimer?.cancel();
    _pollTimer = null;
    try {
      await pollLiveLists();
    } catch (_) {
      // Ek poll bigde to bhi silsila band na ho.
    }
    _schedulePoll();
  }

  /// Ek poll: teeno live list backend se lao, naye item ginno.
  /// Login na ho ya pehla poll abhi chal raha ho to kuch nahi hota.
  /// Backend band ho to purani (live ya demo) list waisi hi rehti hai
  /// aur agla poll dheere hota hai (nextPollDelay).
  Future<void> pollLiveLists() async {
    if (!isLoggedIn || _liveFetchInFlight) return;
    _liveFetchInFlight = true;
    try {
      final List<Object?> results =
          await Future.wait<Object?>(<Future<Object?>>[
        _tryFetch<List<SupplierOrder>>(api.fetchOrders),
        _tryFetch<List<QuoteRequest>>(api.fetchQuotes),
        _tryFetch<List<ServiceBooking>>(api.fetchServiceBookings),
      ]);
      if (!isLoggedIn) return; // beech mein logout ho gaya
      final List<SupplierOrder>? remoteOrders =
          results[0] as List<SupplierOrder>?;
      final List<QuoteRequest>? remoteQuotes =
          results[1] as List<QuoteRequest>?;
      final List<ServiceBooking>? remoteServices =
          results[2] as List<ServiceBooking>?;
      // Services par backend abhi 403 deta hai, isliye backend zinda
      // hai ya nahi ye orders/quotes se tay hota hai.
      final bool backendAlive = remoteOrders != null || remoteQuotes != null;
      _pollFailures = backendAlive ? 0 : _pollFailures + 1;
      int newOrders = 0;
      int newQuotes = 0;
      int newServices = 0;
      if (remoteOrders != null) newOrders = _applyOrders(remoteOrders);
      if (remoteQuotes != null) newQuotes = _applyQuotes(remoteQuotes);
      if (remoteServices != null) {
        newServices = _applyServices(remoteServices);
      } else {
        servicesLive = false;
      }
      if (backendAlive || remoteServices != null) notifyListeners();
      _emitArrival(newOrders, newQuotes, newServices);
    } finally {
      _liveFetchInFlight = false;
    }
  }

  Future<T?> _tryFetch<T>(Future<T> Function() fetch) async {
    try {
      return await fetch();
    } catch (_) {
      return null;
    }
  }

  void _emitArrival(int newOrders, int newQuotes, int newServices) {
    final LiveArrival arrival = LiveArrival(
      orders: newOrders,
      quotes: newQuotes,
      services: newServices,
    );
    if (arrival.total > 0 && !_arrivals.isClosed) {
      _arrivals.add(arrival);
    }
  }

  /// Aayi hui ids mein se nayi ginno. Baseline (pehli live list) par
  /// kuch naya nahi ginna jata. Jo item list se gayab ho gaya uska
  /// unseen badge bhi hata do.
  int _registerIds(
    List<String> ids,
    Set<String> known,
    Set<String> unseen, {
    required bool baselineDone,
  }) {
    final Set<String> current = ids.where((String id) => id.isNotEmpty).toSet();
    int fresh = 0;
    if (baselineDone) {
      for (final String id in current) {
        if (!known.contains(id) && unseen.add(id)) fresh++;
      }
    }
    known.addAll(current);
    unseen.removeWhere((String id) => !current.contains(id));
    return fresh;
  }

  /// Naye (unseen) item list mein sabse upar, baaki ka order waisa hi.
  List<T> _unseenFirst<T>(
    List<T> list,
    String Function(T item) idOf,
    Set<String> unseen,
  ) {
    if (unseen.isEmpty) return list;
    return <T>[
      ...list.where((T item) => unseen.contains(idOf(item))),
      ...list.where((T item) => !unseen.contains(idOf(item))),
    ];
  }

  /// Backend orders lagao; return kitne naye aaye. Local delivery
  /// progress/ETA/location poll se udd na jaye, isliye purane order
  /// se aage badhi hui local values rakhi jati hain.
  int _applyOrders(List<SupplierOrder> remote) {
    final Map<String, SupplierOrder> oldById = <String, SupplierOrder>{
      for (final SupplierOrder o in orders) o.id: o,
    };
    for (final SupplierOrder r in remote) {
      final SupplierOrder? old = oldById[r.id];
      if (old != null && r.status == 'OUT_FOR_DELIVERY') {
        if (old.deliveryProgress > r.deliveryProgress) {
          r.deliveryProgress = old.deliveryProgress;
          r.etaMinutes = old.etaMinutes;
        }
        r.currentLat ??= old.currentLat;
        r.currentLng ??= old.currentLng;
      }
    }
    // Backend naye pehle bhejta hai ya purane, unseen hamesha upar.
    final List<SupplierOrder> list = remote.reversed.toList();
    final int fresh = _registerIds(
      list.map((SupplierOrder o) => o.id).toList(),
      _knownOrderIds,
      _unseenOrderIds,
      baselineDone: _ordersBaselineDone,
    );
    _ordersBaselineDone = true;
    orders = _unseenFirst<SupplierOrder>(
        list, (SupplierOrder o) => o.id, _unseenOrderIds);
    _fillOrderDistances();
    ordersLive = true;
    return fresh;
  }

  int _applyQuotes(List<QuoteRequest> remote) {
    // Reply backend par na gaya ho (demo save) to poll use mita na de.
    final Map<String, QuoteRequest> oldById = <String, QuoteRequest>{
      for (final QuoteRequest q in quotes) q.id: q,
    };
    for (final QuoteRequest r in remote) {
      final QuoteRequest? old = oldById[r.id];
      if (old != null && r.status == 'PENDING' && old.status != 'PENDING') {
        r.status = old.status;
        r.replyPrice = old.replyPrice;
        r.replyNote = old.replyNote;
      }
    }
    final int fresh = _registerIds(
      remote.map((QuoteRequest q) => q.id).toList(),
      _knownQuoteIds,
      _unseenQuoteIds,
      baselineDone: _quotesBaselineDone,
    );
    _quotesBaselineDone = true;
    quotes = _unseenFirst<QuoteRequest>(
        remote, (QuoteRequest q) => q.id, _unseenQuoteIds);
    quotesLive = true;
    return fresh;
  }

  int _applyServices(List<ServiceBooking> remote) {
    // Confirm/cancel backend par na gaya ho to poll use mita na de.
    final Map<String, ServiceBooking> oldById = <String, ServiceBooking>{
      for (final ServiceBooking b in serviceBookings) b.id: b,
    };
    for (final ServiceBooking r in remote) {
      final ServiceBooking? old = oldById[r.id];
      if (old != null && r.status == 'PENDING' && old.status != 'PENDING') {
        r.status = old.status;
      }
    }
    final int fresh = _registerIds(
      remote.map((ServiceBooking b) => b.id).toList(),
      _knownServiceIds,
      _unseenServiceIds,
      baselineDone: _servicesBaselineDone,
    );
    _servicesBaselineDone = true;
    serviceBookings = _unseenFirst<ServiceBooking>(
        remote, (ServiceBooking b) => b.id, _unseenServiceIds);
    servicesLive = true;
    return fresh;
  }

  /// Order ki doori dukaan se customer tak (backend distanceKm nahi
  /// bhejta, destination coordinates bhejta hai).
  void _fillOrderDistances() {
    final double? lat = shopLat;
    final double? lng = shopLng;
    if (lat == null || lng == null) return;
    for (final SupplierOrder o in orders) {
      if (o.distanceKm == null &&
          o.destinationLat != null &&
          o.destinationLng != null) {
        o.distanceKm =
            haversineKm(lat, lng, o.destinationLat!, o.destinationLng!);
      }
    }
  }

  void _applyDashboard(Map<String, dynamic> dash) {
    double? asDouble(dynamic v) =>
        v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
    int? asInt(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');

    final dynamic supplier = dash['supplier'];
    if (supplier is Map) {
      final dynamic open = supplier['openNow'] ?? supplier['isOpen'];
      if (open is bool) shopOpen = open;
      rating = asDouble(supplier['rating']) ?? rating;
      shopDistanceKm = asDouble(supplier['distanceKm']) ?? shopDistanceKm;
      shopLat = asDouble(supplier['latitude']) ?? shopLat;
      shopLng = asDouble(supplier['longitude']) ?? shopLng;
      final String name =
          (supplier['shopName'] ?? supplier['name'] ?? '').toString();
      if (name.isNotEmpty) shopName = name;
      final String owner = (supplier['ownerName'] ?? '').toString();
      if (owner.isNotEmpty) ownerName = owner;
      final String addr =
          (supplier['area'] ?? supplier['address'] ?? '').toString();
      if (addr.isNotEmpty) area = addr;
    }
    if (api.userName != null && api.userName!.isNotEmpty) {
      ownerName = api.userName!;
    }
    _remoteEarnings = asDouble(dash['earnings']) ?? _remoteEarnings;
    _remoteTotalSales = asDouble(dash['totalSales']) ?? _remoteTotalSales;
    _remotePendingQuotes = asInt(dash['pendingQuotes']) ?? _remotePendingQuotes;
    final dynamic low = dash['lowStock'];
    _remoteLowStock =
        (low is List ? low.length : asInt(low)) ?? _remoteLowStock;
    _fillOrderDistances();
  }

  // ---- Dashboard stats ----
  int get newOrdersCount =>
      orders.where((SupplierOrder o) => o.status == 'PLACED').length;

  int get todayOrdersCount =>
      orders.where((SupplierOrder o) => o.isToday && o.isActive).length +
      orders
          .where((SupplierOrder o) => o.isToday && o.status == 'DELIVERED')
          .length;

  int get activeOrdersCount =>
      orders.where((SupplierOrder o) => o.isActive).length;

  int get pendingQuotesCount => quotesLive
      ? quotes.where((QuoteRequest q) => q.status == 'PENDING').length
      : (_remotePendingQuotes ??
          quotes.where((QuoteRequest q) => q.status == 'PENDING').length);

  int get pendingServicesCount =>
      serviceBookings.where((ServiceBooking b) => b.status == 'PENDING').length;

  int get inStockCount =>
      products.where((SupplierProduct p) => p.inStock).length;

  List<SupplierProduct> get lowStockProducts =>
      products.where((SupplierProduct p) => p.isLowStock).toList();

  int get lowStockCount => productsLive
      ? lowStockProducts.length
      : (_remoteLowStock ?? lowStockProducts.length);

  /// Aaj ki kamai: aaj delivered hue orders ka total.
  double get todayEarnings => orders
      .where((SupplierOrder o) => o.status == 'DELIVERED' && o.isToday)
      .fold<double>(0, (double sum, SupplierOrder o) => sum + o.total);

  double get deliveredEarnings => orders
      .where((SupplierOrder o) => o.status == 'DELIVERED')
      .fold<double>(0, (double sum, SupplierOrder o) => sum + o.total);

  /// Total kamai — backend dashboard ka number ho to wahi.
  double get totalEarnings => _remoteEarnings ?? deliveredEarnings;

  double get totalSales => _remoteTotalSales ?? deliveredEarnings;

  double get pipelineValue => orders
      .where((SupplierOrder o) => o.isActive)
      .fold<double>(0, (double sum, SupplierOrder o) => sum + o.total);

  /// Paas ke customer orders, doori ke hisaab se (sabse paas pehle).
  List<SupplierOrder> get nearbyOrders {
    final List<SupplierOrder> active =
        orders.where((SupplierOrder o) => o.isActive).toList();
    active.sort((SupplierOrder a, SupplierOrder b) =>
        (a.distanceKm ?? 999).compareTo(b.distanceKm ?? 999));
    return active;
  }

  // ---- Dukaan open/closed ----
  /// Local turant badalta hai, backend try hota hai.
  /// Return: true = backend par save hua, false = sirf local (demo).
  /// NOTE: backend mein abhi iska endpoint hi nahi hai, isliye live
  /// mode mein bhi false aayega aur screen "(demo)" dikhayegi.
  Future<bool> setShopOpen(bool open) async {
    shopOpen = open;
    notifyListeners();
    try {
      await api.setStoreOpen(open);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---- Orders ----
  /// Status aage badhao: PLACED -> CONFIRMED -> PACKED ->
  /// OUT_FOR_DELIVERY -> DELIVERED. Return true = backend par save hua.
  /// Live mode mein backend mana kare to status wapas purana ho jata hai.
  Future<bool> advanceOrder(SupplierOrder order) async {
    final String? next = order.nextStatus;
    if (next == null) return false;
    final String previous = order.status;
    _unseenOrderIds.remove(order.id);
    order.status = next;
    if (next == 'OUT_FOR_DELIVERY' && order.deliveryProgress <= 0.15) {
      order.deliveryProgress = 0.55;
      final double d = order.distanceKm ?? 3;
      order.etaMinutes = (d * 6 + 5).round();
    }
    if (next == 'DELIVERED') {
      order.deliveryProgress = 1;
      order.etaMinutes = 0;
      stopLiveSharing(order.id);
    }
    notifyListeners();
    try {
      await api.updateOrderStatus(order.id, next);
      return true;
    } catch (_) {
      if (backendConnected) {
        order.status = previous;
        notifyListeners();
      }
      return false;
    }
  }

  Future<bool> cancelOrder(SupplierOrder order) async {
    final String previous = order.status;
    _unseenOrderIds.remove(order.id);
    order.status = 'CANCELLED';
    stopLiveSharing(order.id);
    notifyListeners();
    try {
      await api.updateOrderStatus(order.id, 'CANCELLED');
      return true;
    } catch (_) {
      if (backendConnected) {
        order.status = previous;
        notifyListeners();
      }
      return false;
    }
  }

  /// "Location Bhejo": pehle phone ki asli GPS location maango.
  /// GPS mile to wahi backend par jati hai (customer ke map par dikhti
  /// hai). GPS na mile (permission mana / GPS band) to dukaan se
  /// customer ki taraf badhte hue demo coordinates jate hain, aur
  /// result se screen par saaf likha aata hai ki demo location gayi.
  Future<LocationSendResult> sendOrderLocation(SupplierOrder order) async {
    order.deliveryProgress =
        (order.deliveryProgress + 0.15).clamp(0.0, 1.0).toDouble();
    notifyListeners();

    double? lat;
    double? lng;
    bool realGps = false;
    final LocationResult gps = await locationService.requestAndFetch();
    if (gps.status == LocationStatus.granted && gps.location != null) {
      lat = gps.location!.latitude;
      lng = gps.location!.longitude;
      realGps = true;
      order.currentLat = lat;
      order.currentLng = lng;
      if (order.destinationLat != null && order.destinationLng != null) {
        final double km =
            haversineKm(lat, lng, order.destinationLat!, order.destinationLng!);
        // Sheher mein ~25 km/h maan kar ETA.
        order.etaMinutes = (km * 2.4 + 5).ceil();
        final double totalKm = order.distanceKm ?? km;
        if (totalKm > 0) {
          order.deliveryProgress =
              (1 - km / totalKm).clamp(0.05, 0.98).toDouble();
        }
      }
    } else {
      // Demo coordinates: dukaan -> customer line par progress ke hisaab se.
      final double fromLat = shopLat ?? 28.6201;
      final double fromLng = shopLng ?? 77.2135;
      final double toLat = order.destinationLat ?? fromLat + 0.01;
      final double toLng = order.destinationLng ?? fromLng + 0.01;
      lat = fromLat + (toLat - fromLat) * order.deliveryProgress;
      lng = fromLng + (toLng - fromLng) * order.deliveryProgress;
      final double remaining = 1 - order.deliveryProgress;
      final double totalMinutes = (order.distanceKm ?? 3) * 6 + 5;
      order.etaMinutes = (totalMinutes * remaining).ceil();
    }
    notifyListeners();

    try {
      await api.updateOrderLocation(
        order.id,
        latitude: lat,
        longitude: lng,
        etaMinutes: order.etaMinutes,
      );
      return realGps
          ? LocationSendResult.liveGps
          : LocationSendResult.liveDemoCoords;
    } catch (_) {
      return LocationSendResult.demoLocal;
    }
  }

  bool isLiveSharing(String orderId) => liveSharingOrderIds.contains(orderId);

  /// Live location chalu/band: chalu ho to har 20 second mein GPS
  /// location backend par jati hai, jab tak order deliver/cancel na ho.
  Future<LocationSendResult?> toggleLiveSharing(SupplierOrder order) async {
    if (liveSharingOrderIds.contains(order.id)) {
      stopLiveSharing(order.id);
      notifyListeners();
      return null;
    }
    liveSharingOrderIds.add(order.id);
    notifyListeners();
    final LocationSendResult first = await sendOrderLocation(order);
    _liveTimer ??= Timer.periodic(const Duration(seconds: 20), (_) {
      for (final String id in liveSharingOrderIds.toList()) {
        final SupplierOrder? o = _orderById(id);
        if (o == null || o.status != 'OUT_FOR_DELIVERY') {
          stopLiveSharing(id);
        } else {
          sendOrderLocation(o);
        }
      }
      if (liveSharingOrderIds.isEmpty) {
        _liveTimer?.cancel();
        _liveTimer = null;
      }
    });
    return first;
  }

  SupplierOrder? _orderById(String id) {
    for (final SupplierOrder o in orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  void stopLiveSharing(String orderId) {
    liveSharingOrderIds.remove(orderId);
    if (liveSharingOrderIds.isEmpty) {
      _liveTimer?.cancel();
      _liveTimer = null;
    }
  }

  void stopAllLiveSharing() {
    liveSharingOrderIds.clear();
    _liveTimer?.cancel();
    _liveTimer = null;
  }

  // ---- Products ----
  /// Return true = backend par save hua.
  Future<bool> saveProduct(SupplierProduct product,
      {required bool isNew}) async {
    if (isNew && !products.contains(product)) {
      products = <SupplierProduct>[product, ...products];
    }
    notifyListeners();
    try {
      if (isNew) {
        final SupplierProduct created = await api.createProduct(product);
        // Backend photo/variants save nahi karta, isliye local product
        // hi rakho, sirf backend wali asli id le lo.
        if (created.id.isNotEmpty) product.id = created.id;
      } else {
        await api.updateProduct(product);
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  String newProductId() => 'p${_productCounter++}';

  Future<bool> toggleStock(SupplierProduct product, bool value) async {
    product.inStock = value;
    if (value && product.stock == 0) {
      product.stock = 100;
    }
    if (!value) {
      // Out of stock = stock 0, taaki backend/customer ko bhi wahi dikhe.
      product.stock = 0;
    }
    notifyListeners();
    try {
      await api.updateProduct(product);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteProduct(SupplierProduct product) async {
    products.removeWhere((SupplierProduct p) => p.id == product.id);
    notifyListeners();
    try {
      await api.deleteProduct(product.id);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---- Quotes ----
  Future<bool> replyQuote(QuoteRequest quote, double price, String note) async {
    _unseenQuoteIds.remove(quote.id);
    quote.status = 'RESPONDED';
    quote.replyPrice = price;
    quote.replyNote = note;
    notifyListeners();
    try {
      await api.respondQuote(quote.id, price, note);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---- Expert services ----
  /// Booking confirm/complete/cancel. Backend mein supplier ko abhi
  /// access nahi hai (403), isliye ye local rehta hai; endpoint khulte
  /// hi apne aap backend par jayega. Return true = backend par gaya.
  Future<bool> updateServiceStatus(
      ServiceBooking booking, String status) async {
    _unseenServiceIds.remove(booking.id);
    booking.status = status;
    notifyListeners();
    try {
      await api.updateServiceBookingStatus(booking.id, status);
      return true;
    } catch (_) {
      return false;
    }
  }

  void updateShop({
    String? shop,
    String? owner,
    String? areaName,
    String? phoneNumber,
    bool? open,
  }) {
    if (shop != null && shop.trim().isNotEmpty) shopName = shop.trim();
    if (owner != null && owner.trim().isNotEmpty) ownerName = owner.trim();
    if (areaName != null && areaName.trim().isNotEmpty) {
      area = areaName.trim();
    }
    if (phoneNumber != null && phoneNumber.trim().isNotEmpty) {
      phone = phoneNumber.trim();
    }
    if (open != null) shopOpen = open;
    notifyListeners();
  }
}
