import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

/// API error. [statusCode] null matlab backend tak pahuncha hi nahi
/// (band hai / galat IP / network nahi) — tabhi demo fallback chalega.
/// Status code aaya matlab backend ne mana kiya (galat OTP, 403, ...),
/// wo error user ko dikhana chahiye, demo mein chhupana nahi.
class ApiException implements Exception {
  final int? statusCode;
  final String message;
  const ApiException(this.message, {this.statusCode});

  bool get isNetwork => statusCode == null;

  @override
  String toString() => message;
}

/// Splyzo supplier API service. Base /api/v1, response {success, data},
/// error {success:false, error:"..."}.
///
/// Backend address teen tareeke se milta hai (upar wala pehle):
/// 1. App ke andar Backend Setting mein dala gaya IP/URL (phone par save
///    rehta hai) — phone se computer backend jodne ke liye yahi hai.
/// 2. --dart-define=API_BASE_URL=... (build/run time par)
/// 3. Default http://10.0.2.2:4000/api/v1 (Android emulator ka localhost)
class ApiService {
  String baseUrl;
  String? token;

  /// Login ke baad backend se mili supplier pehchan (products list ke
  /// liye zaroori hai, kyunki GET /supplier/products backend mein hai
  /// hi nahi — list GET /products?supplierId=... se aati hai).
  String? supplierId;
  String? userName;

  /// Login (OTP ya Google) par backend se mila approval status.
  /// 'pending' matlab supplier account admin approval ka wait kar raha
  /// hai — tab orders wali main screen nahi khulni chahiye.
  /// Null matlab backend ne status bheja hi nahi (purana flow = approved).
  String? approvalStatus;

  bool get isApprovalPending => isPendingApproval(approvalStatus);

  /// Backend status ke alag-alag roop ('pending', 'PENDING_APPROVAL',
  /// 'awaiting-approval'...) ek hi matlab mein samjho.
  static bool isPendingApproval(Object? status) {
    if (status == null) return false;
    final String s = status.toString().trim().toLowerCase();
    return s == 'pending' ||
        s == 'pending_approval' ||
        s == 'pending-approval' ||
        s == 'awaiting_approval' ||
        s == 'awaiting-approval' ||
        s == 'under_review' ||
        s == 'under-review';
  }

  ApiService({String? baseUrl})
      : baseUrl = normalizeBaseUrl(baseUrl ??
            const String.fromEnvironment(
              'API_BASE_URL',
              defaultValue: 'http://10.0.2.2:4000/api/v1',
            ));

  /// User jo bhi daale use sahi base URL banao:
  /// "192.168.1.10"            -> http://192.168.1.10:4000/api/v1
  /// "192.168.1.10:4000"       -> http://192.168.1.10:4000/api/v1
  /// "http://192.168.1.10:4000"-> http://192.168.1.10:4000/api/v1
  /// "https://api.example.com" -> https://api.example.com/api/v1
  /// Poora ".../api/v1" dala ho to waisa hi rehta hai.
  static String normalizeBaseUrl(String input) {
    String s = input.trim();
    if (s.isEmpty) return s;
    if (!s.contains('://')) s = 'http://$s';
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    final Uri? uri = Uri.tryParse(s);
    if (uri == null || uri.host.isEmpty) return s;
    final bool hasPath = uri.path.isNotEmpty && uri.path != '/';
    if (!hasPath) {
      // Sirf IP/host dala hai: local network par backend port 4000 hai.
      final bool localHost = uri.host == 'localhost' ||
          RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(uri.host);
      final int? port = uri.hasPort ? uri.port : (localHost ? 4000 : null);
      return Uri(
        scheme: uri.scheme,
        host: uri.host,
        port: port,
        path: '/api/v1',
      ).toString();
    }
    return s;
  }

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
    dynamic body;
    if (res.body.isNotEmpty) {
      try {
        body = jsonDecode(res.body);
      } catch (_) {
        body = null;
      }
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      String message = 'API error ${res.statusCode}';
      if (body is Map && body['error'] != null) {
        message = body['error'].toString();
      }
      throw ApiException(message, statusCode: res.statusCode);
    }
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

  Future<dynamic> _request(Future<http.Response> call) async {
    try {
      final http.Response res = await call.timeout(const Duration(seconds: 6));
      return _decode(res);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
          'Backend se jawab nahi aaya (timeout). IP aur Wi-Fi check karo.');
    } catch (_) {
      throw const ApiException(
          'Backend connect nahi ho raha. Computer par backend chalu hai aur phone-computer same Wi-Fi par hain, ye check karo.');
    }
  }

  Future<dynamic> _get(String path) =>
      _request(http.get(_uri(path), headers: _headers));

  Future<dynamic> _send(String method, String path,
      [Map<String, dynamic>? body]) {
    final Uri uri = _uri(path);
    final String? encoded = body == null ? null : jsonEncode(body);
    switch (method) {
      case 'POST':
        return _request(http.post(uri, headers: _headers, body: encoded));
      case 'PATCH':
        return _request(http.patch(uri, headers: _headers, body: encoded));
      case 'DELETE':
        return _request(http.delete(uri, headers: _headers));
      default:
        return _request(http.get(uri, headers: _headers));
    }
  }

  /// Backend zinda hai ya nahi (setting screen ke Test button ke liye).
  Future<bool> healthCheck() async {
    await _get('/health');
    return true;
  }

  // ---- Auth (OTP) ----

  /// POST /auth/request-otp. Demo mode mein backend demoOtp bhi bhejta hai.
  Future<Map<String, dynamic>> requestOtp(String phone) async {
    final dynamic data =
        await _send('POST', '/auth/request-otp', <String, dynamic>{
      'phone': phone,
      'role': 'supplier',
    });
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  /// Login response {token, user{...}, approvalStatus?} ko save karo.
  /// approvalStatus upar bhi aa sakta hai aur user ke andar bhi.
  Map<String, dynamic> _applyAuthResponse(dynamic data) {
    if (data is Map) {
      final Map<String, dynamic> map = Map<String, dynamic>.from(data);
      if (map['token'] != null) token = map['token'].toString();
      Object? status = map['approvalStatus'];
      final dynamic user = map['user'];
      if (user is Map) {
        if (user['supplierId'] != null) {
          supplierId = user['supplierId'].toString();
        }
        if (user['name'] != null) userName = user['name'].toString();
        status ??= user['approvalStatus'] ?? user['supplierApprovalStatus'];
      }
      approvalStatus = status?.toString();
      // Caller ko bhi ek hi jagah status mile, chahe backend ne
      // jahan bhi bheja ho.
      if (approvalStatus != null) map['approvalStatus'] = approvalStatus;
      return map;
    }
    throw const ApiException('Login response samajh nahi aaya');
  }

  /// POST /auth/verify-otp -> {token, user{id,name,phone,role,supplierId}}
  Future<Map<String, dynamic>> verifyOtp(String phone, String otp) async {
    final dynamic data =
        await _send('POST', '/auth/verify-otp', <String, dynamic>{
      'phone': phone,
      'otp': otp,
      'role': 'supplier',
    });
    return _applyAuthResponse(data);
  }

  /// POST /auth/google {idToken, role:'supplier'}
  ///   -> {token, user, approvalStatus}
  /// approvalStatus 'pending' aaye to supplier admin approval ka wait
  /// karega; approved ho to normal dashboard khulega.
  Future<Map<String, dynamic>> googleLogin(String idToken) async {
    final dynamic data = await _send('POST', '/auth/google', <String, dynamic>{
      'idToken': idToken,
      'role': 'supplier',
    });
    return _applyAuthResponse(data);
  }

  // ---- Dashboard / Orders ----

  /// GET /supplier/dashboard
  /// {supplier{...}, totalOrders, pendingOrders, totalProducts, lowStock,
  ///  earnings, totalSales, pendingQuotes, recentOrders}
  Future<Map<String, dynamic>> fetchDashboard() async {
    final dynamic data = await _get('/supplier/dashboard');
    if (data is Map) {
      final Map<String, dynamic> map = Map<String, dynamic>.from(data);
      final dynamic supplier = map['supplier'];
      if (supplier is Map && supplier['id'] != null) {
        supplierId = supplier['id'].toString();
      }
      return map;
    }
    throw const ApiException('Dashboard response samajh nahi aaya');
  }

  /// GET /orders — supplier ko sirf apni dukaan ke orders milte hain.
  Future<List<SupplierOrder>> fetchOrders() async {
    return _asList(await _get('/orders')).map(SupplierOrder.fromJson).toList();
  }

  /// PATCH /orders/:id/status
  /// Status: CONFIRMED / PACKED / OUT_FOR_DELIVERY / DELIVERED / CANCELLED
  Future<void> updateOrderStatus(String orderId, String status) async {
    await _send('PATCH', '/orders/$orderId/status',
        <String, dynamic>{'status': status});
  }

  /// PATCH /orders/:id/location {latitude, longitude, etaMinutes}
  /// Customer app ke tracking map par yahi location dikhti hai.
  Future<void> updateOrderLocation(
    String orderId, {
    required double latitude,
    required double longitude,
    required int etaMinutes,
  }) async {
    await _send('PATCH', '/orders/$orderId/location', <String, dynamic>{
      'latitude': latitude,
      'longitude': longitude,
      'etaMinutes': etaMinutes,
    });
  }

  // ---- Bulk quotes ----

  Future<List<QuoteRequest>> fetchQuotes() async {
    return _asList(await _get('/quotes')).map(QuoteRequest.fromJson).toList();
  }

  /// PATCH /quotes/:id/respond {price, message}
  Future<void> respondQuote(String quoteId, double price, String note) async {
    await _send('PATCH', '/quotes/$quoteId/respond', <String, dynamic>{
      'price': price,
      'message': note,
    });
  }

  // ---- Expert services ----

  /// GET /services/bookings — NOTE: backend abhi supplier ko yahan 403
  /// deta hai ("sirf customer/admin"), isliye live mode mein bhi ye list
  /// demo rehti hai aur screen par saaf note dikhta hai.
  Future<List<ServiceBooking>> fetchServiceBookings() async {
    return _asList(await _get('/services/bookings'))
        .map(ServiceBooking.fromJson)
        .toList();
  }

  /// PATCH /services/bookings/:id/status — backend mein abhi admin-only
  /// hai, supplier ko 403 milega; endpoint khulte hi ye apne aap chalega.
  Future<void> updateServiceBookingStatus(
      String bookingId, String status) async {
    await _send('PATCH', '/services/bookings/$bookingId/status',
        <String, dynamic>{'status': status});
  }

  // ---- Products ----

  /// Apne products ki list. Backend mein GET /supplier/products nahi hai,
  /// isliye GET /products?supplierId=apni-id use hota hai.
  Future<List<SupplierProduct>> fetchProducts() async {
    final String? sid = supplierId;
    if (sid == null || sid.isEmpty) {
      throw const ApiException('Supplier id nahi mili, pehle login karo');
    }
    return _asList(await _get('/products?supplierId=$sid'))
        .map(SupplierProduct.fromJson)
        .toList();
  }

  Map<String, String>? _categoryIds;

  /// Category naam -> backend categoryId (jaise Cement -> cat-cement).
  /// Product banane mein categoryId zaroori hai; form mein sirf naam hai.
  Future<String?> _resolveCategoryId(SupplierProduct product) async {
    try {
      if (_categoryIds == null) {
        final List<Map<String, dynamic>> cats =
            _asList(await _get('/categories'));
        _categoryIds = <String, String>{
          for (final Map<String, dynamic> c in cats) ...<String, String>{
            (c['name'] ?? '').toString().toLowerCase():
                (c['id'] ?? '').toString(),
            (c['slug'] ?? '').toString().toLowerCase():
                (c['id'] ?? '').toString(),
          },
        };
      }
      final String name = product.category.trim().toLowerCase();
      final String? byName = _categoryIds![name];
      if (byName != null && byName.isNotEmpty) return byName;
      // "Sand" jaisi category ka backend naam "Sand & Aggregate" hai.
      for (final MapEntry<String, String> e in _categoryIds!.entries) {
        if (e.key.startsWith(name) && e.value.isNotEmpty) return e.value;
      }
    } catch (_) {
      // Categories na milein to neeche wala fallback chalega.
    }
    if (product.categoryId != null && product.categoryId!.isNotEmpty) {
      return product.categoryId;
    }
    final String slug = product.category
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    return slug.isEmpty ? null : 'cat-$slug';
  }

  Future<Map<String, dynamic>> _productBody(SupplierProduct product) async {
    final Map<String, dynamic> body = product.toJson();
    final String? categoryId = await _resolveCategoryId(product);
    if (categoryId != null) body['categoryId'] = categoryId;
    return body;
  }

  /// POST /supplier/products. NOTE: backend abhi imageUrl aur variants
  /// save nahi karta (photo khaali kar deta hai), isliye caller local
  /// product hi rakhta hai, sirf backend wali id le leta hai.
  Future<SupplierProduct> createProduct(SupplierProduct product) async {
    final dynamic data =
        await _send('POST', '/supplier/products', await _productBody(product));
    if (data is Map) {
      return SupplierProduct.fromJson(Map<String, dynamic>.from(data));
    }
    return product;
  }

  Future<void> updateProduct(SupplierProduct product) async {
    await _send('PATCH', '/supplier/products/${product.id}',
        await _productBody(product));
  }

  Future<void> deleteProduct(String productId) async {
    await _send('DELETE', '/supplier/products/$productId');
  }

  // ---- Dukaan open/closed ----

  /// NOTE: backend mein dukaan open/closed save karne ka endpoint abhi
  /// hai hi nahi (PATCH /supplier/store = 404, PATCH /me openNow ko
  /// ignore kar deta hai). Isliye sirf /supplier/store try hota hai;
  /// fail ho to caller saaf "(demo)" dikhata hai, jhootha "save ho gaya"
  /// nahi bolta. Backend mein endpoint bante hi ye apne aap live hoga.
  Future<void> setStoreOpen(bool open) async {
    await _send('PATCH', '/supplier/store', <String, dynamic>{
      'openNow': open,
    });
  }
}
