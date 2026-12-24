import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

/// Splyzo supplier API service. Base /api/v1, response {success, data}.
/// Base URL --dart-define=API_BASE_URL se aata hai
/// (default Android emulator: http://10.0.2.2:4000/api/v1).
/// Method fail ho to exception throw hota hai; caller demo fallback use
/// karta hai, taaki backend band ho to bhi app poori chale.
class ApiService {
  final String baseUrl;
  String? token;

  ApiService({String? baseUrl})
      : baseUrl = baseUrl ??
            const String.fromEnvironment(
              'API_BASE_URL',
              defaultValue: 'http://10.0.2.2:4000/api/v1',
            );

  Map<String, String> get _headers => <String, String>{
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Uri _uri(String path) {
    final String clean = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$clean$path');
  }

  dynamic _decode(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('API error ${res.statusCode}');
    }
    if (res.body.isEmpty) return null;
    final dynamic body = jsonDecode(res.body);
    if (body is Map && body.containsKey('data')) return body['data'];
    return body;
  }

  /// List response kabhi seedhi list, kabhi {items/orders/...: [...]} hoti hai.
  List<Map<String, dynamic>> _asList(dynamic data) {
    dynamic list = data;
    if (data is Map) {
      for (final String key in <String>[
        'items',
        'orders',
        'quotes',
        'bookings',
        'products',
        'results',
      ]) {
        if (data[key] is List) {
          list = data[key];
          break;
        }
      }
    }
    if (list is List) {
      return list
          .whereType<Map>()
          .map((Map e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return <Map<String, dynamic>>[];
  }

  Future<dynamic> _get(String path) async {
    final http.Response res = await http
        .get(_uri(path), headers: _headers)
        .timeout(const Duration(seconds: 5));
    return _decode(res);
  }

  Future<dynamic> _send(String method, String path,
      [Map<String, dynamic>? body]) async {
    final Uri uri = _uri(path);
    final String? encoded = body == null ? null : jsonEncode(body);
    final Future<http.Response> call;
    switch (method) {
      case 'POST':
        call = http.post(uri, headers: _headers, body: encoded);
        break;
      case 'PATCH':
        call = http.patch(uri, headers: _headers, body: encoded);
        break;
      case 'DELETE':
        call = http.delete(uri, headers: _headers);
        break;
      default:
        call = http.get(uri, headers: _headers);
    }
    final http.Response res = await call.timeout(const Duration(seconds: 5));
    return _decode(res);
  }

  Future<void> requestOtp(String phone) async {
    await _send('POST', '/auth/request-otp', <String, dynamic>{
      'phone': phone,
      'role': 'supplier',
    });
  }

  Future<bool> verifyOtp(String phone, String otp) async {
    final dynamic data =
        await _send('POST', '/auth/verify-otp', <String, dynamic>{
      'phone': phone,
      'otp': otp,
      'role': 'supplier',
    });
    if (data is Map && data['token'] != null) {
      token = data['token'].toString();
    }
    return true;
  }

  /// GET /supplier/dashboard
  /// {supplier{openNow,distanceKm,rating...}, totalOrders, pendingOrders,
  ///  totalProducts, lowStock, earnings, totalSales, pendingQuotes,
  ///  recentOrders}
  Future<Map<String, dynamic>> fetchDashboard() async {
    final dynamic data = await _get('/supplier/dashboard');
    if (data is Map) return Map<String, dynamic>.from(data);
    throw Exception('Dashboard response samajh nahi aaya');
  }

  Future<List<SupplierOrder>> fetchOrders() async {
    return _asList(await _get('/orders')).map(SupplierOrder.fromJson).toList();
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    await _send('PATCH', '/orders/$orderId/status',
        <String, dynamic>{'status': status});
  }

  /// PATCH /orders/:id/location — delivery boy ki live location.
  /// Backend mein ye endpoint ban raha hai; fail ho to caller demo
  /// local progress dikhata hai.
  Future<void> updateOrderLocation(
    String orderId, {
    required double progress,
    required int etaMinutes,
  }) async {
    // Demo coordinates (Lal Bazar area) progress ke saath aage badhte hain.
    final double lat = 26.8467 + progress * 0.01;
    final double lng = 80.9462 + progress * 0.01;
    await _send('PATCH', '/orders/$orderId/location', <String, dynamic>{
      'progress': progress,
      'etaMinutes': etaMinutes,
      'latitude': lat,
      'longitude': lng,
      'lat': lat,
      'lng': lng,
    });
  }

  Future<List<QuoteRequest>> fetchQuotes() async {
    return _asList(await _get('/quotes')).map(QuoteRequest.fromJson).toList();
  }

  Future<void> respondQuote(String quoteId, double price, String note) async {
    await _send('PATCH', '/quotes/$quoteId/respond', <String, dynamic>{
      'price': price,
      'message': note,
      'note': note,
    });
  }

  /// GET /services/bookings — supplier ko 403 mil sakta hai,
  /// tab caller demo list dikhata hai.
  Future<List<ServiceBooking>> fetchServiceBookings() async {
    return _asList(await _get('/services/bookings'))
        .map(ServiceBooking.fromJson)
        .toList();
  }

  Future<List<SupplierProduct>> fetchProducts() async {
    return _asList(await _get('/supplier/products'))
        .map(SupplierProduct.fromJson)
        .toList();
  }

  Future<SupplierProduct> createProduct(SupplierProduct product) async {
    final dynamic data =
        await _send('POST', '/supplier/products', product.toJson());
    if (data is Map) {
      return SupplierProduct.fromJson(Map<String, dynamic>.from(data));
    }
    return product;
  }

  Future<void> updateProduct(SupplierProduct product) async {
    await _send('PATCH', '/supplier/products/${product.id}', product.toJson());
  }

  Future<void> deleteProduct(String productId) async {
    await _send('DELETE', '/supplier/products/$productId');
  }

  /// Dukaan open/closed. Pehle PATCH /supplier/store, fail ho to
  /// PATCH /me try hota hai. Dono fail hon to exception — caller
  /// local state hi rakhta hai (demo mode).
  Future<void> setStoreOpen(bool open) async {
    final Map<String, dynamic> body = <String, dynamic>{
      'openNow': open,
      'isOpen': open,
      'open': open,
    };
    try {
      await _send('PATCH', '/supplier/store', body);
    } catch (_) {
      await _send('PATCH', '/me', body);
    }
  }
}
