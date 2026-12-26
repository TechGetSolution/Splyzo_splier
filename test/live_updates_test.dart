import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splyzo_supplier/api_service.dart';
import 'package:splyzo_supplier/app_state.dart';
import 'package:splyzo_supplier/models.dart';
import 'package:splyzo_supplier/shell.dart';
import 'package:splyzo_supplier/theme.dart';

/// Nakli backend: list test ke haath mein, fail bhi kar sakte hain.
class FakeApi extends ApiService {
  List<SupplierOrder> orderList = <SupplierOrder>[];
  List<QuoteRequest> quoteList = <QuoteRequest>[];
  List<ServiceBooking> serviceList = <ServiceBooking>[];
  bool fail = false;
  bool servicesFail = false;
  int fetchCount = 0;

  void _check() {
    fetchCount++;
    if (fail) throw const ApiException('backend band hai');
  }

  @override
  Future<List<SupplierOrder>> fetchOrders() async {
    _check();
    return List<SupplierOrder>.of(orderList);
  }

  @override
  Future<List<QuoteRequest>> fetchQuotes() async {
    _check();
    return List<QuoteRequest>.of(quoteList);
  }

  @override
  Future<List<ServiceBooking>> fetchServiceBookings() async {
    _check();
    if (servicesFail) {
      throw const ApiException('sirf customer/admin', statusCode: 403);
    }
    return List<ServiceBooking>.of(serviceList);
  }

  @override
  Future<void> updateOrderStatus(String orderId, String status) async {}

  @override
  Future<void> respondQuote(String quoteId, double price, String note) async {}

  @override
  Future<void> updateServiceBookingStatus(
      String bookingId, String status) async {}
}

SupplierOrder makeOrder(String id) => SupplierOrder(
      id: id,
      customerName: 'Test Customer',
      customerPhone: '9000000000',
      title: 'Cement × 10',
      total: 3850,
      status: 'PLACED',
      address: 'Lal Bazar',
      dateLabel: 'Today, 10:00 AM',
    );

QuoteRequest makeQuote(String id) => QuoteRequest(
      id: id,
      customerName: 'Test Customer',
      category: 'Cement',
      quantity: '200 bag',
      site: 'Lal Bazar',
      dateLabel: 'Today',
      notes: '',
      status: 'PENDING',
    );

ServiceBooking makeBooking(String id) => ServiceBooking(
      id: id,
      serviceName: 'Plumber',
      customerName: 'Test Customer',
      customerPhone: '9000000000',
      address: 'Lal Bazar',
      dateLabel: 'Today',
      price: 499,
      status: 'PENDING',
    );

SupplierState loggedInState(FakeApi api) {
  api.token = 'test-token';
  return SupplierState(api: api);
}

void main() {
  test('pehli live list baseline hai, uske baad naya item unseen banta hai',
      () async {
    final FakeApi api = FakeApi()
      ..orderList = <SupplierOrder>[makeOrder('ord-1')]
      ..quoteList = <QuoteRequest>[makeQuote('quo-1')]
      ..serviceList = <ServiceBooking>[makeBooking('sb-1')];
    final SupplierState state = loggedInState(api);
    final List<LiveArrival> arrivals = <LiveArrival>[];
    final sub = state.liveArrivals.listen(arrivals.add);
    addTearDown(sub.cancel);
    addTearDown(state.dispose);

    // Login wali pehli list: kuch bhi "naya" nahi, koi banner nahi.
    await state.pollLiveLists();
    expect(state.unseenOrdersCount, 0);
    expect(state.unseenQuotesCount, 0);
    expect(state.unseenServicesCount, 0);
    expect(arrivals, isEmpty);

    // Naya order + quote + booking aaya.
    api.orderList = <SupplierOrder>[makeOrder('ord-2'), makeOrder('ord-1')];
    api.quoteList = <QuoteRequest>[makeQuote('quo-1'), makeQuote('quo-2')];
    api.serviceList = <ServiceBooking>[
      makeBooking('sb-1'),
      makeBooking('sb-2')
    ];
    await state.pollLiveLists();
    expect(state.unseenOrdersCount, 1);
    expect(state.unseenQuotesCount, 1);
    expect(state.unseenServicesCount, 1);
    expect(state.isNewOrder('ord-2'), isTrue);
    expect(state.isNewQuote('quo-2'), isTrue);
    expect(state.isNewService('sb-2'), isTrue);
    // Naye item list mein sabse upar.
    expect(state.orders.first.id, 'ord-2');
    expect(state.quotes.first.id, 'quo-2');
    expect(state.serviceBookings.first.id, 'sb-2');
    // Banner/snackbar ki khabar ek saath gayi.
    await Future<void>.delayed(Duration.zero);
    expect(arrivals.length, 1);
    expect(arrivals.single.message, contains('Naya order aaya'));
    expect(arrivals.single.message, contains('bulk quote'));
    expect(arrivals.single.message, contains('service booking'));

    // Wahi list dobara poll ho to dobara naya nahi ginna jata.
    await state.pollLiveLists();
    await Future<void>.delayed(Duration.zero);
    expect(state.unseenOrdersCount, 1);
    expect(arrivals.length, 1);
  });

  test('item dekhne/action par naya badge hat jata hai', () async {
    final FakeApi api = FakeApi()
      ..orderList = <SupplierOrder>[makeOrder('ord-1')];
    final SupplierState state = loggedInState(api);
    addTearDown(state.dispose);
    await state.pollLiveLists();
    api.orderList = <SupplierOrder>[
      makeOrder('ord-1'),
      makeOrder('ord-2'),
      makeOrder('ord-3'),
    ];
    api.quoteList = <QuoteRequest>[makeQuote('quo-9')];
    await state.pollLiveLists();
    expect(state.unseenOrdersCount, 2);
    expect(state.unseenQuotesCount, 1);

    // Card tap = dekh liya.
    state.markOrderSeen('ord-2');
    expect(state.unseenOrdersCount, 1);
    expect(state.isNewOrder('ord-2'), isFalse);

    // Accept karne par bhi badge hat jata hai.
    final SupplierOrder ord3 =
        state.orders.firstWhere((SupplierOrder o) => o.id == 'ord-3');
    await state.advanceOrder(ord3);
    expect(state.unseenOrdersCount, 0);

    // Quote reply par bhi.
    await state.replyQuote(state.quotes.single, 72000, 'delivery free');
    expect(state.unseenQuotesCount, 0);
  });

  test('backend band ho to list waisi rehti hai aur poll dheere ho jata hai',
      () async {
    final FakeApi api = FakeApi()
      ..orderList = <SupplierOrder>[makeOrder('ord-1')];
    final SupplierState state = loggedInState(api);
    addTearDown(state.dispose);
    await state.pollLiveLists();
    expect(state.nextPollDelay, const Duration(seconds: 10));

    api.fail = true;
    await state.pollLiveLists();
    expect(state.orders.single.id, 'ord-1'); // purani live list bachi rahi
    expect(state.nextPollDelay, const Duration(seconds: 30));
    await state.pollLiveLists();
    expect(state.nextPollDelay, const Duration(seconds: 60));
    await state.pollLiveLists();
    expect(state.nextPollDelay, const Duration(seconds: 60)); // cap

    // Backend wapas: turant 10 second par, naya order pakda gaya.
    api.fail = false;
    api.orderList = <SupplierOrder>[makeOrder('ord-1'), makeOrder('ord-2')];
    await state.pollLiveLists();
    expect(state.nextPollDelay, const Duration(seconds: 10));
    expect(state.unseenOrdersCount, 1);
  });

  test('services 403 de to bhi orders/quotes live rehte hain', () async {
    final FakeApi api = FakeApi()
      ..servicesFail = true
      ..orderList = <SupplierOrder>[makeOrder('ord-1')];
    final SupplierState state = loggedInState(api);
    addTearDown(state.dispose);
    await state.pollLiveLists();
    expect(state.ordersLive, isTrue);
    expect(state.servicesLive, isFalse);
    expect(state.nextPollDelay, const Duration(seconds: 10));
  });

  test('login na ho (demo) to poll backend ko haath nahi lagata', () async {
    final FakeApi api = FakeApi();
    final SupplierState state = SupplierState(api: api);
    addTearDown(state.dispose);
    state.startLiveUpdates();
    expect(state.livePollingActive, isFalse);
    await state.pollLiveLists();
    expect(api.fetchCount, 0);
  });

  testWidgets('har 10 second poll, screen band par band, wapas par turant',
      (WidgetTester tester) async {
    final FakeApi api = FakeApi()
      ..orderList = <SupplierOrder>[makeOrder('ord-1')];
    final SupplierState state = loggedInState(api);
    await state.pollLiveLists(); // baseline
    final int afterBaseline = api.fetchCount;

    state.startLiveUpdates();
    expect(state.livePollingActive, isTrue);
    await tester.pump(const Duration(seconds: 9));
    expect(api.fetchCount, afterBaseline); // abhi nahi
    await tester.pump(const Duration(seconds: 1));
    expect(api.fetchCount, greaterThan(afterBaseline)); // 10s par poll

    // Screen band / background: timer band, poll nahi.
    state.setLiveForeground(false);
    expect(state.livePollingActive, isFalse);
    final int whileAway = api.fetchCount;
    await tester.pump(const Duration(seconds: 60));
    expect(api.fetchCount, whileAway);

    // Wapas khula: turant poll.
    state.setLiveForeground(true);
    await tester.pump();
    expect(api.fetchCount, greaterThan(whileAway));

    state.stopLiveUpdates();
    state.dispose();
  });

  testWidgets(
      '320dp par snackbar, nav badge, NAYA highlight; tap par badge hate',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final FakeApi api = FakeApi()
      ..orderList = <SupplierOrder>[makeOrder('ord-1')];
    final SupplierState state = loggedInState(api);
    await state.pollLiveLists(); // baseline, koi badge nahi

    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: MainShell(state: state)),
    );
    await tester.pump();
    expect(find.text('NAYA'), findsNothing);
    expect(tester.takeException(), isNull);

    // Backend par naya order aaya; agla poll use uthayega.
    api.orderList = <SupplierOrder>[makeOrder('ord-1'), makeOrder('ord-2')];
    await state.pollLiveLists();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // Snackbar banner + bottom nav par count badge.
    expect(find.text('Naya order aaya'), findsOneWidget);
    expect(find.text('Dekho'), findsOneWidget);
    expect(find.text('1'), findsWidgets);

    // Dekho dabao: Orders tab, naya card upar NAYA badge ke saath.
    await tester.tap(find.text('Dekho'));
    await tester.pumpAndSettle();
    expect(find.text('NAYA'), findsOneWidget);
    expect(find.textContaining('1 naya order aaya hai'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Card par tap = dekh liya, badge/highlight/hint sab hate.
    await tester.tap(find.text('Order #ord-2'));
    await tester.pumpAndSettle();
    expect(state.unseenOrdersCount, 0);
    expect(find.text('NAYA'), findsNothing);
    expect(find.textContaining('1 naya order aaya hai'), findsNothing);
    expect(tester.takeException(), isNull);

    // Shell band hone par polling timer bhi band (pending timer na bache).
    await tester.pumpWidget(const SizedBox());
    expect(state.livePollingActive, isFalse);
    state.dispose();
  });

  testWidgets('tablet (1024dp) par rail badge dikhta hai, overflow nahi',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final FakeApi api = FakeApi()
      ..orderList = <SupplierOrder>[makeOrder('ord-1')]
      ..quoteList = <QuoteRequest>[makeQuote('quo-1')];
    final SupplierState state = loggedInState(api);
    await state.pollLiveLists(); // baseline
    api.quoteList = <QuoteRequest>[makeQuote('quo-1'), makeQuote('quo-2')];
    await state.pollLiveLists();
    expect(state.unseenQuotesCount, 1);

    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: MainShell(state: state)),
    );
    await tester.pump();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('1'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
}
