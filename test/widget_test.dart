import 'package:flutter_test/flutter_test.dart';
import 'package:splyzo_supplier/app_state.dart';
import 'package:splyzo_supplier/models.dart';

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
    final bool synced = await state.sendOrderLocation(order);
    expect(synced, isFalse);
    expect(order.deliveryProgress, greaterThan(beforeProgress));
    expect(order.etaMinutes, lessThan(beforeEta));
  });
}
