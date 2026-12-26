import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splyzo_supplier/app_state.dart';
import 'package:splyzo_supplier/models.dart';
import 'package:splyzo_supplier/screens_auth.dart';
import 'package:splyzo_supplier/screens_main.dart';
import 'package:splyzo_supplier/screens_manage.dart';
import 'package:splyzo_supplier/shell.dart';
import 'package:splyzo_supplier/theme.dart';

SupplierState longState() {
  final SupplierState s = SupplierState();
  s.shopName = 'Shree Balaji Building Materials And Hardware Suppliers';
  s.ownerName = 'Mohammad Salman Qureshi';
  s.area = 'Lal Bazar, Station Road Ke Paas, Rampur District';
  for (final SupplierProduct p in s.products) {
    p.name = '${p.name} Premium Quality Extra Strong Long Product Name';
    p.brand = 'UltraTech Premium Brand Name';
    p.price = 123456;
    p.mrp = 150000;
    p.discountPrice = 123456;
    p.stock = 12345;
    for (final ProductVariant v in p.variants) {
      v.label = '${v.label} extra large pack size variant';
      v.price = 123456;
      v.stock = 12345;
    }
  }
  return s;
}

Map<String, Widget Function(SupplierState)> screens() =>
    <String, Widget Function(SupplierState)>{
      'Login': (SupplierState s) => LoginScreen(state: s),
      'Otp': (SupplierState s) => OtpScreen(state: s, phone: '9876543210'),
      'Shell(Dashboard)': (SupplierState s) => MainShell(state: s),
      'Dashboard': (SupplierState s) => DashboardScreen(
            state: s,
            onOpenOrders: () {},
            onOpenProducts: () {},
            onOpenQuotes: () {},
            onOpenServices: () {},
            onOpenEarnings: () {},
          ),
      'Earnings': (SupplierState s) => EarningsScreen(state: s),
      'Orders': (SupplierState s) => OrdersScreen(state: s),
      'Products': (SupplierState s) => ProductsScreen(state: s),
      'Quotes': (SupplierState s) => QuotesScreen(state: s),
      'Services': (SupplierState s) => ServicesScreen(state: s),
      'Profile': (SupplierState s) => ShopProfileScreen(
            state: s,
            onOpenEarnings: () {},
            onOpenServices: () {},
            onLogout: () {},
          ),
    };

void main() {
  final List<Size> sizes = <Size>[
    const Size(320, 568),
    const Size(360, 740),
    const Size(412, 915),
    const Size(800, 1280),
  ];
  for (final double scale in <double>[1.0, 1.3]) {
    for (final Size size in sizes) {
      for (final MapEntry<String, Widget Function(SupplierState)> e
          in screens().entries) {
        testWidgets(
            'audit ${e.key} ${size.width.toInt()}x${size.height.toInt()} scale$scale',
            (WidgetTester tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);
          final SupplierState state = longState();
          await tester.pumpWidget(
            MaterialApp(
              theme: buildAppTheme(),
              builder: (BuildContext context, Widget? child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: e.value(state),
            ),
          );
          await tester.pump();
          final List<String> errors = <String>[];
          Object? ex = tester.takeException();
          if (ex != null) errors.add('$ex');
          // Scroll main scrollable to bottom in steps to render below-fold.
          final Finder scrollables = find.byType(Scrollable);
          if (scrollables.evaluate().isNotEmpty) {
            for (int i = 0; i < 8; i++) {
              await tester.drag(scrollables.first, const Offset(0, -500));
              await tester.pump();
              ex = tester.takeException();
              if (ex != null) errors.add('scroll$i: $ex');
            }
          }
          if (errors.isNotEmpty) {
            // ignore: avoid_print
            print('OVERFLOW ${e.key} ${size.width} scale$scale :: '
                '${errors.toSet().join(' || ')}');
          }
          expect(errors, isEmpty,
              reason: '${e.key} at $size scale $scale overflowed');
        });
      }
    }
  }

  Future<void> pumpScreen(
    WidgetTester tester,
    Size size,
    double scale,
    Widget screen,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        builder: (BuildContext context, Widget? child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: screen,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  }

  for (final (Size, double) cfg in <(Size, double)>[
    (const Size(320, 640), 1.3),
    (const Size(360, 740), 1.0),
  ]) {
    final String tag = '${cfg.$1.width.toInt()}dp scale${cfg.$2}';

    testWidgets('splash + login flow $tag', (WidgetTester tester) async {
      addTearDown(tester.view.reset);
      await pumpScreen(
          tester, cfg.$1, cfg.$2, SplashScreen(state: longState()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('Supplier Login'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shell saare tabs $tag', (WidgetTester tester) async {
      addTearDown(tester.view.reset);
      await pumpScreen(tester, cfg.$1, cfg.$2, MainShell(state: longState()));
      for (final String label in <String>[
        'Orders',
        'Products',
        'Quotes',
        'Services',
        'Profile',
        'Dashboard',
      ]) {
        await tester.tap(find.text(label).last);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'tab $label');
        final Finder scrollables = find.byType(Scrollable);
        if (scrollables.evaluate().isNotEmpty) {
          await tester.drag(scrollables.first, const Offset(0, -600));
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'tab $label scroll');
        }
      }
    });

    testWidgets('product add/edit sheet $tag', (WidgetTester tester) async {
      addTearDown(tester.view.reset);
      await pumpScreen(
          tester, cfg.$1, cfg.$2, ProductsScreen(state: longState()));
      await tester.tap(find.text('Add Product'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final Finder sheetScroll = find.byType(Scrollable).last;
      for (int i = 0; i < 4; i++) {
        await tester.drag(sheetScroll, const Offset(0, -500));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('quote reply dialog $tag', (WidgetTester tester) async {
      addTearDown(tester.view.reset);
      await pumpScreen(
          tester, cfg.$1, cfg.$2, QuotesScreen(state: longState()));
      await tester.scrollUntilVisible(
          find.text('Price ke saath Reply Karo').first, 200);
      await tester.pump();
      await tester.tap(find.text('Price ke saath Reply Karo').first);
      await tester.pumpAndSettle();
      expect(find.text('Reply Bhejo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('order reject dialog $tag', (WidgetTester tester) async {
      addTearDown(tester.view.reset);
      await pumpScreen(
          tester, cfg.$1, cfg.$2, OrdersScreen(state: longState()));
      await tester.scrollUntilVisible(find.text('Reject').first, 300);
      await tester.pump();
      await tester.tap(find.text('Reject').first);
      await tester.pumpAndSettle();
      expect(find.text('Order reject karein?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('profile edit + info dialog $tag', (WidgetTester tester) async {
      addTearDown(tester.view.reset);
      await pumpScreen(
        tester,
        cfg.$1,
        cfg.$2,
        ShopProfileScreen(
          state: longState(),
          onOpenEarnings: () {},
          onOpenServices: () {},
          onLogout: () {},
        ),
      );
      await tester.scrollUntilVisible(find.text('Shop details edit karo'), 200);
      await tester.pump();
      await tester.tap(find.text('Shop details edit karo'));
      await tester.pumpAndSettle();
      expect(find.text('Shop details'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Help & support'), 200);
      await tester.tap(find.text('Help & support'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
