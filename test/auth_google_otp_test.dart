import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splyzo_supplier/api_service.dart';
import 'package:splyzo_supplier/app_state.dart';
import 'package:splyzo_supplier/screens_auth.dart';
import 'package:splyzo_supplier/shell.dart';
import 'package:splyzo_supplier/theme.dart';

/// Backend ki jagah fake API: OTP verify par diya gaya approval status
/// deta hai, resend gin leta hai. Asli HTTP test mein nahi chalegi.
class _FakeApi extends ApiService {
  _FakeApi({this.statusOnVerify, this.verifyError});

  final String? statusOnVerify;
  final ApiException? verifyError;
  int resendCount = 0;
  String? lastOtp;

  @override
  Future<Map<String, dynamic>> verifyOtp(String phone, String otp) async {
    lastOtp = otp;
    final ApiException? err = verifyError;
    if (err != null) throw err;
    token = 'test-token';
    approvalStatus = statusOnVerify;
    return <String, dynamic>{
      'token': token,
      'approvalStatus': approvalStatus,
      'user': <String, dynamic>{'name': 'Test Supplier'},
    };
  }

  @override
  Future<Map<String, dynamic>> requestOtp(String phone) async {
    resendCount++;
    return <String, dynamic>{};
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(360, 740),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(theme: buildAppTheme(), home: screen),
  );
  await tester.pump();
}

Future<void> _enterOtp(WidgetTester tester, String otp) async {
  for (int i = 0; i < otp.length; i++) {
    await tester.enterText(
      find.byKey(ValueKey<String>('otp-box-$i')),
      otp[i],
    );
    await tester.pump();
  }
}

void main() {
  test('approvalStatus pending ke saare roop samajh aate hain', () {
    expect(ApiService.isPendingApproval('pending'), isTrue);
    expect(ApiService.isPendingApproval('PENDING'), isTrue);
    expect(ApiService.isPendingApproval('pending_approval'), isTrue);
    expect(ApiService.isPendingApproval('approved'), isFalse);
    expect(ApiService.isPendingApproval(null), isFalse);
  });

  testWidgets('login par Google button aur ya divider dikhta hai (320dp)',
      (WidgetTester tester) async {
    await _pump(
      tester,
      LoginScreen(state: SupplierState()),
      size: const Size(320, 640),
    );
    expect(find.text('ya'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Google se login karo'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('Google se login karo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bina Google config tap par setup message aata hai, crash nahi',
      (WidgetTester tester) async {
    // Default googleClientId khaali hai (dart-define nahi diya gaya).
    await _pump(tester, LoginScreen(state: SupplierState()));
    await tester.scrollUntilVisible(
      find.text('Google se login karo'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Google se login karo'));
    await tester.pump();
    expect(find.text(googleSetupPendingMessage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('approval pending screen saaf message dikhati hai (320dp)',
      (WidgetTester tester) async {
    await _pump(
      tester,
      ApprovalPendingScreen(state: SupplierState()),
      size: const Size(320, 640),
    );
    expect(find.text('Approval pending hai'), findsOneWidget);
    expect(find.text(approvalPendingMessage), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('OTP ke 6 alag boxes hain aur resend 30s timer se band hai',
      (WidgetTester tester) async {
    final _FakeApi api = _FakeApi();
    await _pump(
      tester,
      OtpScreen(state: SupplierState(api: api), phone: '9811111111'),
      size: const Size(320, 640),
    );
    for (int i = 0; i < 6; i++) {
      expect(find.byKey(ValueKey<String>('otp-box-$i')), findsOneWidget);
    }
    expect(find.text('OTP dobara bhejo (30s)'), findsOneWidget);
    final TextButton resend = tester.widget<TextButton>(
      find.ancestor(
        of: find.text('OTP dobara bhejo (30s)'),
        matching: find.byType(TextButton),
      ),
    );
    expect(resend.onPressed, isNull);
    expect(tester.takeException(), isNull);

    // 30 second baad resend enable ho jata hai aur tap par OTP
    // dobara manga jata hai, timer phir se 30s se shuru hota hai.
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('OTP dobara bhejo'), findsOneWidget);
    await tester.tap(find.text('OTP dobara bhejo'));
    await tester.pump();
    expect(api.resendCount, 1);
    expect(find.text('OTP dobara bhejo (30s)'), findsOneWidget);
    // Pending timer saaf karo taaki test khatm ho sake.
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets(
      '6 digit daalte hi auto verify hota hai, pending par '
      'main screen nahi khulti', (WidgetTester tester) async {
    final _FakeApi api = _FakeApi(statusOnVerify: 'pending');
    final SupplierState state = SupplierState(api: api);
    await _pump(
      tester,
      OtpScreen(state: state, phone: '9811111111', backendReachable: true),
    );
    await _enterOtp(tester, '123456');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(api.lastOtp, '123456');
    expect(find.byType(ApprovalPendingScreen), findsOneWidget);
    expect(find.text(approvalPendingMessage), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('galat OTP par error screen par dikhta hai',
      (WidgetTester tester) async {
    final _FakeApi api = _FakeApi(
      verifyError: const ApiException('OTP galat hai', statusCode: 401),
    );
    await _pump(
      tester,
      OtpScreen(
        state: SupplierState(api: api),
        phone: '9811111111',
        backendReachable: true,
      ),
    );
    await _enterOtp(tester, '999999');
    await tester.pump();
    expect(find.text('OTP galat hai'), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('backend band ho to demo OTP 123456 se dashboard khulta hai',
      (WidgetTester tester) async {
    final _FakeApi api = _FakeApi(
      verifyError: const ApiException('Backend connect nahi ho raha'),
    );
    await _pump(
      tester,
      OtpScreen(state: SupplierState(api: api), phone: '9811111111'),
    );
    await _enterOtp(tester, '123456');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(MainShell), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
