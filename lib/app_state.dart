import 'package:flutter/foundation.dart';

import 'api_service.dart';
import 'demo_data.dart';
import 'models.dart';

/// Supplier app ka state. ChangeNotifier based, koi extra package nahi.
/// Demo data se shuru hota hai; API se data aaye to replace ho jata hai.
/// Har API call alag try/catch mein hai — backend band ho ya ek endpoint
/// fail ho (jaise services par 403), baaki app demo data par chalti hai.
class SupplierState extends ChangeNotifier {
  final ApiService api = ApiService();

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
  bool usingDemoData = true;
  int _productCounter = 100;

  // Backend dashboard se aaye numbers (null = local/demo se ginna hai).
  double? _remoteEarnings;
  double? _remoteTotalSales;
  int? _remotePendingQuotes;
  int? _remoteLowStock;

  Future<void> loadRemote() async {
    bool anyLive = false;

    try {
      final Map<String, dynamic> dash = await api.fetchDashboard();
      _applyDashboard(dash);
      anyLive = true;
    } catch (_) {
      // Demo fallback.
    }
    try {
      final List<SupplierOrder> remote = await api.fetchOrders();
      if (remote.isNotEmpty) {
        orders = remote;
        anyLive = true;
      }
    } catch (_) {}
    try {
      final List<QuoteRequest> remote = await api.fetchQuotes();
      if (remote.isNotEmpty) {
        quotes = remote;
        anyLive = true;
      }
    } catch (_) {}
    try {
      final List<SupplierProduct> remote = await api.fetchProducts();
      if (remote.isNotEmpty) {
        products = remote;
        anyLive = true;
      }
    } catch (_) {}
    try {
      // Supplier ko yahan 403 mil sakta hai — tab demo bookings rehti hain.
      final List<ServiceBooking> remote = await api.fetchServiceBookings();
      if (remote.isNotEmpty) {
        serviceBookings = remote;
        anyLive = true;
      }
    } catch (_) {}

    if (anyLive) usingDemoData = false;
    notifyListeners();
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
      final String name =
          (supplier['shopName'] ?? supplier['name'] ?? '').toString();
      if (name.isNotEmpty) shopName = name;
      final String addr =
          (supplier['area'] ?? supplier['address'] ?? '').toString();
      if (addr.isNotEmpty) area = addr;
    }
    _remoteEarnings = asDouble(dash['earnings']) ?? _remoteEarnings;
    _remoteTotalSales = asDouble(dash['totalSales']) ?? _remoteTotalSales;
    _remotePendingQuotes = asInt(dash['pendingQuotes']) ?? _remotePendingQuotes;
    final dynamic low = dash['lowStock'];
    _remoteLowStock =
        (low is List ? low.length : asInt(low)) ?? _remoteLowStock;

    final dynamic recent = dash['recentOrders'];
    if (recent is List && recent.isNotEmpty && orders.isEmpty) {
      orders = recent
          .whereType<Map>()
          .map((Map e) => SupplierOrder.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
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

  int get pendingQuotesCount =>
      _remotePendingQuotes ??
      quotes.where((QuoteRequest q) => q.status == 'PENDING').length;

  int get pendingServicesCount =>
      serviceBookings.where((ServiceBooking b) => b.status == 'PENDING').length;

  int get inStockCount =>
      products.where((SupplierProduct p) => p.inStock).length;

  List<SupplierProduct> get lowStockProducts =>
      products.where((SupplierProduct p) => p.isLowStock).toList();

  int get lowStockCount => _remoteLowStock ?? lowStockProducts.length;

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
  Future<void> advanceOrder(SupplierOrder order) async {
    final String? next = order.nextStatus;
    if (next == null) return;
    order.status = next;
    if (next == 'OUT_FOR_DELIVERY' && order.deliveryProgress <= 0) {
      order.deliveryProgress = 0.1;
      final double d = order.distanceKm ?? 3;
      order.etaMinutes = (d * 6 + 5).round();
    }
    if (next == 'DELIVERED') {
      order.deliveryProgress = 1;
      order.etaMinutes = 0;
    }
    notifyListeners();
    try {
      await api.updateOrderStatus(order.id, next);
    } catch (_) {
      // Demo mode: status local update ho gaya hai.
    }
  }

  Future<void> cancelOrder(SupplierOrder order) async {
    order.status = 'CANCELLED';
    notifyListeners();
    try {
      await api.updateOrderStatus(order.id, 'CANCELLED');
    } catch (_) {}
  }

  /// "Location bhejo": demo location aage badhti hai (progress badhta,
  /// ETA ghatta) aur PATCH /orders/:id/location try hota hai.
  /// Return: true = backend par gaya, false = sirf demo local.
  Future<bool> sendOrderLocation(SupplierOrder order) async {
    order.deliveryProgress =
        (order.deliveryProgress + 0.25).clamp(0.0, 1.0).toDouble();
    final double remaining = 1 - order.deliveryProgress;
    final double totalMinutes = (order.distanceKm ?? 3) * 6 + 5;
    order.etaMinutes = (totalMinutes * remaining).ceil();
    notifyListeners();
    try {
      await api.updateOrderLocation(
        order.id,
        progress: order.deliveryProgress,
        etaMinutes: order.etaMinutes,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---- Products ----
  Future<void> saveProduct(SupplierProduct product,
      {required bool isNew}) async {
    if (isNew) {
      products = <SupplierProduct>[product, ...products];
    }
    notifyListeners();
    try {
      if (isNew) {
        await api.createProduct(product);
      } else {
        await api.updateProduct(product);
      }
    } catch (_) {
      // Demo mode: product local save ho gaya hai.
    }
  }

  String newProductId() => 'p${_productCounter++}';

  Future<void> toggleStock(SupplierProduct product, bool value) async {
    product.inStock = value;
    if (value && product.stock == 0) {
      product.stock = 100;
    }
    notifyListeners();
    try {
      await api.updateProduct(product);
    } catch (_) {}
  }

  Future<void> deleteProduct(SupplierProduct product) async {
    products.removeWhere((SupplierProduct p) => p.id == product.id);
    notifyListeners();
    try {
      await api.deleteProduct(product.id);
    } catch (_) {}
  }

  // ---- Quotes ----
  Future<void> replyQuote(QuoteRequest quote, double price, String note) async {
    quote.status = 'REPLIED';
    quote.replyPrice = price;
    quote.replyNote = note;
    _remotePendingQuotes = null; // local count ab sahi rahega
    notifyListeners();
    try {
      await api.respondQuote(quote.id, price, note);
    } catch (_) {
      // Demo mode: reply local save ho gaya hai.
    }
  }

  // ---- Expert services ----
  /// Booking confirm/complete — abhi local (demo); backend endpoint
  /// aane par yahan API call judegi.
  void updateServiceStatus(ServiceBooking booking, String status) {
    booking.status = status;
    notifyListeners();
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
