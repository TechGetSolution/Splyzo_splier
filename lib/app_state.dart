import 'package:flutter/foundation.dart';

import 'api_service.dart';
import 'demo_data.dart';
import 'models.dart';

/// Supplier app ka state. ChangeNotifier based, koi extra package nahi.
/// Demo data se shuru hota hai; API se data aaye to replace ho jata hai.
class SupplierState extends ChangeNotifier {
  final ApiService api = ApiService();

  List<SupplierProduct> products = demoSupplierProducts();
  List<SupplierOrder> orders = demoSupplierOrders();
  List<QuoteRequest> quotes = demoQuotes();

  String shopName = 'Sharma Traders';
  String ownerName = 'Sharma ji';
  String phone = '';
  String area = 'Lal Bazar';
  double rating = 4.6;
  bool shopOpen = true;
  bool usingDemoData = true;
  int _productCounter = 100;

  Future<void> loadRemote() async {
    try {
      final List<SupplierOrder> remoteOrders = await api.fetchOrders();
      final List<QuoteRequest> remoteQuotes = await api.fetchQuotes();
      bool changed = false;
      if (remoteOrders.isNotEmpty) {
        orders = remoteOrders;
        changed = true;
      }
      if (remoteQuotes.isNotEmpty) {
        quotes = remoteQuotes;
        changed = true;
      }
      if (changed) {
        usingDemoData = false;
        notifyListeners();
      }
    } catch (_) {
      // Demo fallback: demo data already loaded hai.
    }
  }

  // ---- Dashboard stats ----
  int get newOrdersCount =>
      orders.where((SupplierOrder o) => o.status == 'PLACED').length;

  int get activeOrdersCount => orders
      .where((SupplierOrder o) =>
          o.status != 'DELIVERED' && o.status != 'CANCELLED')
      .length;

  int get pendingQuotesCount =>
      quotes.where((QuoteRequest q) => q.status == 'PENDING').length;

  int get inStockCount =>
      products.where((SupplierProduct p) => p.inStock).length;

  double get deliveredEarnings => orders
      .where((SupplierOrder o) => o.status == 'DELIVERED')
      .fold<double>(0, (double sum, SupplierOrder o) => sum + o.total);

  double get pipelineValue => orders
      .where((SupplierOrder o) =>
          o.status != 'DELIVERED' && o.status != 'CANCELLED')
      .fold<double>(0, (double sum, SupplierOrder o) => sum + o.total);

  // ---- Orders ----
  Future<void> advanceOrder(SupplierOrder order) async {
    final String? next = order.nextStatus;
    if (next == null) return;
    order.status = next;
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
    if (!value) {
      // Stock band karne par quantity waisi hi rehti hai.
    } else if (product.stock == 0) {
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
  Future<void> replyQuote(
      QuoteRequest quote, double price, String note) async {
    quote.status = 'REPLIED';
    quote.replyPrice = price;
    quote.replyNote = note;
    notifyListeners();
    try {
      await api.respondQuote(quote.id, price, note);
    } catch (_) {
      // Demo mode: reply local save ho gaya hai.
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
