import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:splyzo_supplier/api_service.dart';
import 'package:splyzo_supplier/app_state.dart';
import 'package:splyzo_supplier/models.dart';
import 'package:splyzo_supplier/screens_auth.dart';
import 'package:splyzo_supplier/theme.dart';

void main() {
  test('dashboard stats demo data se bante hain', () {
    final SupplierState state = SupplierState();
    expect(state.newOrdersCount, 2);
    expect(state.todayOrdersCount, 5);
    expect(state.pendingQuotesCount, 2);
    expect(state.pendingServicesCount, 2);
    expect(state.todayEarnings, 3600);
    expect(state.deliveredEarnings, 13150);
    expect(state.lowStockProducts.length, 2);
    // Sabse paas wala active order pehle aata hai.
    expect(state.nearbyOrders.first.id, 'SPZ-10248');
    expect(state.nearbyOrders.first.distanceKm, 1.2);
  });

  test('naye model fields JSON se parse hote hain', () {
    final SupplierOrder order = SupplierOrder.fromJson(<String, dynamic>{
      'id': 'SPZ-999',
      'contactName': 'Test Customer',
      'contactPhone': '9000000000',
      'total': 720,
      'status': 'PLACED',
      'address': 'Lal Bazar',
      'createdAt': 'Today, 10:00 AM',
      'deliveryType': 'EXPRESS',
      'distanceKm': 2.5,
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'Premium Cement',
          'price': 360,
          'quantity': 2,
          'unit': 'bag',
          'variant': <String, dynamic>{'label': '50kg bag'},
        },
      ],
    });
    expect(order.deliveryType, 'EXPRESS');
    expect(order.deliveryLabel, 'Express • 30 min');
    expect(order.distanceKm, 2.5);
    expect(order.items.single.variantLabel, '50kg bag');
    expect(order.isToday, isTrue);

    final SupplierProduct product = SupplierProduct.fromJson(<String, dynamic>{
      'id': 'p99',
      'name': 'Wall Paint',
      'brand': 'ColourPro',
      'category': 'Paint',
      'price': 650,
      'mrp': 799,
      'discountPrice': 599,
      'deliveryMinutes': 30,
      'unit': 'litre',
      'stock': 12,
      'imageUrl': 'https://example.com/paint.jpg',
      'variants': <Map<String, dynamic>>[
        <String, dynamic>{'label': '1 litre', 'price': 650, 'stock': 12},
        <String, dynamic>{'label': '4 litre', 'price': 2400, 'stock': 6},
      ],
    });
    expect(product.effectivePrice, 599);
    expect(product.discountPercent, 25);
    expect(product.variants.length, 2);
    expect(product.totalStock, 18);
    expect(product.isLowStock, isTrue);

    final ServiceBooking booking = ServiceBooking.fromJson(<String, dynamic>{
      'id': 'SB-1',
      'service': <String, dynamic>{'name': 'Plumber'},
      'customerName': 'Anil',
      'price': 499,
      'status': 'PENDING',
      'distanceKm': 1.5,
    });
    expect(booking.serviceName, 'Plumber');
    expect(booking.statusLabel, 'New booking');
  });

  test('location bhejne par progress badhta aur ETA ghatta hai', () async {
    final SupplierState state = SupplierState();
    final SupplierOrder order = state.orders
        .firstWhere((SupplierOrder o) => o.status == 'OUT_FOR_DELIVERY');
    final double beforeProgress = order.deliveryProgress;
    final int beforeEta = order.etaMinutes;
    // Backend band hai, phir bhi demo local update hona chahiye.
    final LocationSendResult result = await state.sendOrderLocation(order);
    expect(result, LocationSendResult.demoLocal);
    expect(order.deliveryProgress, greaterThan(beforeProgress));
    expect(order.etaMinutes, lessThan(beforeEta));
  });

  test('backend address normalize hota hai (sirf IP bhi chalega)', () {
    expect(ApiService.normalizeBaseUrl('192.168.1.10'),
        'http://192.168.1.10:4000/api/v1');
    expect(ApiService.normalizeBaseUrl('192.168.1.10:4000'),
        'http://192.168.1.10:4000/api/v1');
    expect(ApiService.normalizeBaseUrl('http://192.168.1.10:4000/'),
        'http://192.168.1.10:4000/api/v1');
    expect(ApiService.normalizeBaseUrl('http://192.168.1.10:4000/api/v1'),
        'http://192.168.1.10:4000/api/v1');
    expect(ApiService.normalizeBaseUrl('https://api.example.com'),
        'https://api.example.com/api/v1');
    expect(
        ApiService.normalizeBaseUrl('10.0.2.2'), 'http://10.0.2.2:4000/api/v1');
  });

  test('backend ke asli JSON fields parse hote hain', () {
    // Backend quote: material/quantity/unit/deliveryAddress/note/
    // supplierPrice/supplierMessage, status RESPONDED.
    final QuoteRequest quote = QuoteRequest.fromJson(<String, dynamic>{
      'id': 'quo-501',
      'supplierId': 'sup-sharma',
      'material': 'Cement',
      'quantity': 200,
      'unit': 'bag',
      'note': 'best bulk rate do',
      'deliveryAddress': 'Lal Bazar site',
      'status': 'RESPONDED',
      'supplierPrice': 72000,
      'supplierMessage': 'Delivery free',
      'createdAt': '2026-12-26T10:00:00.000Z',
    });
    expect(quote.category, 'Cement');
    expect(quote.quantity, '200 bag');
    expect(quote.site, 'Lal Bazar site');
    expect(quote.notes, 'best bulk rate do');
    expect(quote.replyPrice, 72000);
    expect(quote.replyNote, 'Delivery free');

    // Backend service booking: charge/preferredDate/preferredTime/note.
    final ServiceBooking booking = ServiceBooking.fromJson(<String, dynamic>{
      'id': 'sb-1',
      'serviceName': 'Plumber',
      'charge': 499,
      'address': 'House 21',
      'contactName': 'Demo Customer',
      'contactPhone': '9876543210',
      'preferredDate': '2026-12-27',
      'preferredTime': '10 AM',
      'note': 'Kitchen sink leak',
      'status': 'PENDING',
    });
    expect(booking.price, 499);
    expect(booking.customerName, 'Demo Customer');
    expect(booking.notes, 'Kitchen sink leak');
    expect(booking.dateLabel, contains('10 AM'));

    // Backend order: destination/current coordinates + etaMinutes.
    final SupplierOrder order = SupplierOrder.fromJson(<String, dynamic>{
      'id': 'ord-1001',
      'contactName': 'Demo Customer',
      'contactPhone': '9876543210',
      'total': 7700,
      'status': 'OUT_FOR_DELIVERY',
      'address': 'House 21, Lal Bazar',
      'createdAt': DateTime.now().toIso8601String(),
      'destinationLat': 28.6139,
      'destinationLng': 77.2090,
      'currentLat': 28.6175,
      'currentLng': 77.2115,
      'etaMinutes': 15,
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'UltraTech PPC Cement 50kg',
          'price': 385,
          'quantity': 20,
          'unit': 'bag',
        },
      ],
    });
    expect(order.destinationLat, 28.6139);
    expect(order.currentLat, 28.6175);
    expect(order.etaMinutes, 15);
    expect(order.isToday, isTrue);
    expect(order.dateLabel, startsWith('Today'));
  });

  test('Fresh Green theme ke rang customer app jaise hain', () {
    expect(AppColors.primary, const Color(0xFF1E9E4A));
    expect(AppColors.primaryDark, const Color(0xFF147A38));
    expect(AppColors.primaryLight, const Color(0xFF4CC96F));
    expect(AppColors.orange, const Color(0xFFFF7A00));
    expect(AppColors.background, const Color(0xFFF6FBF3));
    expect(AppColors.logoNavy, const Color(0xFF062158));
    final ThemeData theme = buildAppTheme();
    expect(theme.scaffoldBackgroundColor, AppColors.background);
    expect(theme.colorScheme.primary, AppColors.primary);
  });

  testWidgets('backend setting sheet 320dp par overflow nahi karti',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final SupplierState state = SupplierState();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: LoginScreen(state: state),
      ),
    );
    await tester.pump();
    expect(find.text('SUPPLIER APP'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Backend Server Setting (computer ka IP)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Backend Server Setting (computer ka IP)'));
    await tester.pumpAndSettle();
    expect(find.text('Backend Server Setting'), findsOneWidget);
    expect(find.text('Test Connection'), findsOneWidget);
    expect(find.text('Save Karo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
