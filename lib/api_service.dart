import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

/// Splyzo supplier API service. Contract: docs/MASTER_PLAN.md (base /api/v1).
/// Base URL --dart-define=API_BASE_URL se aata hai.
/// Method fail ho to exception throw hota hai; caller demo fallback use
/// karta hai, taaki backend band ho to bhi app chale.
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
    final String clean =
        baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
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

  List<Map<String, dynamic>> _asList(dynamic data) {
    if (data is List) {
      return data
          .whereType<Map>()
          .map((Map e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return <Map<String, dynamic>>[];
  }

  Future<void> requestOtp(String phone) async {
    final http.Response res = await http
        .post(
          _uri('/auth/request-otp'),
          headers: _headers,
          body: jsonEncode(<String, dynamic>{
            'phone': phone,
            'role': 'supplier',
          }),
        )
        .timeout(const Duration(seconds: 5));
    _decode(res);
  }

  Future<bool> verifyOtp(String phone, String otp) async {
    final http.Response res = await http
        .post(
          _uri('/auth/verify-otp'),
          headers: _headers,
          body: jsonEncode(<String, dynamic>{
            'phone': phone,
            'otp': otp,
            'role': 'supplier',
          }),
        )
        .timeout(const Duration(seconds: 5));
    final dynamic data = _decode(res);
    if (data is Map && data['token'] != null) {
      token = data['token'].toString();
    }
    return true;
  }

  Future<Map<String, dynamic>> fetchDashboard() async {
    final http.Response res = await http
        .get(_uri('/supplier/dashboard'), headers: _headers)
        .timeout(const Duration(seconds: 5));
    final dynamic data = _decode(res);
    if (data is Map) return Map<String, dynamic>.from(data);
    throw Exception('Dashboard response samajh nahi aaya');
  }

  Future<List<SupplierOrder>> fetchOrders() async {
    final http.Response res = await http
        .get(_uri('/orders'), headers: _headers)
        .timeout(const Duration(seconds: 5));
    return _asList(_decode(res)).map(SupplierOrder.fromJson).toList();
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    final http.Response res = await http
        .patch(
          _uri('/orders/$orderId/status'),
          headers: _headers,
          body: jsonEncode(<String, dynamic>{'status': status}),
        )
        .timeout(const Duration(seconds: 5));
    _decode(res);
  }

  Future<List<QuoteRequest>> fetchQuotes() async {
    final http.Response res = await http
        .get(_uri('/quotes'), headers: _headers)
        .timeout(const Duration(seconds: 5));
    return _asList(_decode(res)).map(QuoteRequest.fromJson).toList();
  }

  Future<void> respondQuote(
      String quoteId, double price, String note) async {
    final http.Response res = await http
        .patch(
          _uri('/quotes/$quoteId/respond'),
          headers: _headers,
          body: jsonEncode(<String, dynamic>{
            'price': price,
            'note': note,
          }),
        )
        .timeout(const Duration(seconds: 5));
    _decode(res);
  }

  Future<SupplierProduct> createProduct(SupplierProduct product) async {
    final http.Response res = await http
        .post(
          _uri('/supplier/products'),
          headers: _headers,
          body: jsonEncode(product.toJson()),
        )
        .timeout(const Duration(seconds: 5));
    final dynamic data = _decode(res);
    if (data is Map) {
      return SupplierProduct.fromJson(Map<String, dynamic>.from(data));
    }
    return product;
  }

  Future<void> updateProduct(SupplierProduct product) async {
    final http.Response res = await http
        .patch(
          _uri('/supplier/products/${product.id}'),
          headers: _headers,
          body: jsonEncode(product.toJson()),
        )
        .timeout(const Duration(seconds: 5));
    _decode(res);
  }

  Future<void> deleteProduct(String productId) async {
    final http.Response res = await http
        .delete(_uri('/supplier/products/$productId'), headers: _headers)
        .timeout(const Duration(seconds: 5));
    _decode(res);
  }
}
