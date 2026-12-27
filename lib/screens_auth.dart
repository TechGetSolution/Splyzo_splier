import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'api_service.dart';
import 'app_state.dart';
import 'shell.dart';
import 'theme.dart';
import 'widgets.dart';

/// Google Sign-In ka Web Client ID build time par aata hai:
/// --dart-define=GOOGLE_WEB_CLIENT_ID=xxxx.apps.googleusercontent.com
/// Abhi config (google-services.json / web client ID) nahi hai, isliye
/// ye khaali rahega aur Google button setup-pending message dikhayega,
/// crash nahi karega. OTP login waise hi chalega.
const String googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

const String googleSetupPendingMessage =
    'Google login setup baki hai — abhi mobile OTP se login karo';

const String approvalPendingMessage =
    'Aapka supplier account admin approval ke liye gaya hai. '
    'Approve hote hi orders milne lagenge.';

/// Logo + orange SUPPLIER badge. Logo ka background navy #062158 hai,
/// isliye iske peeche wahi rang rakha hai taaki logo screen se match kare.
class SupplierLogoBadge extends StatelessWidget {
  final double maxWidth;
  const SupplierLogoBadge({super.key, this.maxWidth = 264});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              'assets/logo_wide.png',
              width: double.infinity,
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.orange,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            'SUPPLIER APP',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}

class SplashScreen extends StatefulWidget {
  final SupplierState state;
  const SplashScreen({super.key, required this.state});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Phone par save backend IP lagao (login se pehle zaroori hai).
    widget.state.initSettings();
    _timer = Timer(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => LoginScreen(state: widget.state),
        ),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Poora background logo wala navy, taaki logo alag se chipka na lage.
      backgroundColor: AppColors.logoNavy,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const SupplierLogoBadge(),
              const SizedBox(height: 16),
              const Text(
                'Apni dukaan, apne orders,\nsab ek hi app mein',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 36),
              const CircularProgressIndicator(color: AppColors.orange),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  final SupplierState state;

  /// Test ke liye override ho sakta hai; asli app mein dart-define wala.
  final String googleClientId;
  const LoginScreen({
    super.key,
    required this.state,
    this.googleClientId = googleWebClientId,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _phone = TextEditingController();
  bool _loading = false;
  bool _googleLoading = false;
  String? _googleMessage;

  /// GoogleSignIn ek hi baar initialize hota hai (plugin ki shart).
  static bool _googleInitialized = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    final String phone = _phone.text.trim();
    bool demoMode = false;
    try {
      await widget.state.api.requestOtp(phone);
    } on ApiException catch (e) {
      if (!e.isNetwork) {
        // Backend ne mana kiya (jaise galat number) — error dikhao.
        if (!mounted) return;
        setState(() => _loading = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
        return;
      }
      // Backend band hai: demo mode mein OTP screen khulegi.
      demoMode = true;
    }
    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OtpScreen(
          state: widget.state,
          phone: phone,
          backendReachable: !demoMode,
        ),
      ),
    );
  }

  /// Google se login: idToken lekar backend POST /auth/google
  /// (role supplier) bhejo. Config na ho to setup-pending message,
  /// crash kabhi nahi. approvalStatus pending aaye to orders wali
  /// main screen mein mat ghusao — pending screen dikhao.
  Future<void> _googleLogin() async {
    if (_googleLoading) return;
    final String clientId = widget.googleClientId.trim();
    if (clientId.isEmpty) {
      setState(() => _googleMessage = googleSetupPendingMessage);
      return;
    }
    setState(() {
      _googleLoading = true;
      _googleMessage = null;
    });
    try {
      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize(serverClientId: clientId);
        _googleInitialized = true;
      }
      final GoogleSignInAccount account =
          await GoogleSignIn.instance.authenticate();
      final String? idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        if (!mounted) return;
        setState(() {
          _googleLoading = false;
          _googleMessage =
              'Google se login token nahi mila — mobile OTP se login karo';
        });
        return;
      }
      await widget.state.api.googleLogin(idToken);
    } on GoogleSignInException catch (e) {
      if (!mounted) return;
      setState(() {
        _googleLoading = false;
        _googleMessage = e.code == GoogleSignInExceptionCode.canceled
            ? 'Google login cancel ho gaya — mobile OTP se login karo'
            : 'Google login nahi ho paya — mobile OTP se login karo';
      });
      return;
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _googleLoading = false;
        _googleMessage = e.isNetwork
            ? 'Backend connect nahi hai, isliye Google login abhi nahi '
                'hoga — mobile OTP se login karo'
            : e.message;
      });
      return;
    } catch (_) {
      // Plugin/config ki koi bhi gadbad app crash na kare.
      if (!mounted) return;
      setState(() {
        _googleLoading = false;
        _googleMessage = googleSetupPendingMessage;
      });
      return;
    }
    if (!mounted) return;
    if (widget.state.api.isApprovalPending) {
      setState(() => _googleLoading = false);
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => ApprovalPendingScreen(state: widget.state),
        ),
        (Route<dynamic> r) => false,
      );
      return;
    }
    widget.state.updateShop(owner: widget.state.api.userName);
    await widget.state.loadRemote();
    if (!mounted) return;
    setState(() => _googleLoading = false);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => MainShell(state: widget.state),
      ),
      (Route<dynamic> r) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ResponsiveBody(
          maxWidth: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(height: 28),
                // Logo wali jagah ka background logo ke navy se match.
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                  decoration: BoxDecoration(
                    color: AppColors.logoNavy,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Center(
                    child: SupplierLogoBadge(maxWidth: 220),
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'Supplier Login',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Dukaan ke registered mobile number par OTP aayega.',
                  style: TextStyle(color: AppColors.textGrey, fontSize: 15),
                ),
                const SizedBox(height: 32),
                Form(
                  key: _formKey,
                  child: TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Mobile number',
                      hintText: '98111 11111',
                      prefixText: '+91 ',
                      prefixIcon: Icon(Icons.phone_android_outlined),
                      counterText: '',
                    ),
                    validator: (String? v) {
                      final String value = v?.trim() ?? '';
                      if (!RegExp(r'^[6-9]\d{9}$').hasMatch(value)) {
                        return 'Sahi 10-digit mobile number daalo';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Send OTP',
                  loading: _loading,
                  onPressed: _sendOtp,
                ),
                const SizedBox(height: 18),
                const Row(
                  children: <Widget>[
                    Expanded(child: Divider(color: AppColors.border)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'ya',
                        style: TextStyle(
                          color: AppColors.textGrey,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: AppColors.border)),
                  ],
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: _googleLoading ? null : _googleLogin,
                  icon: _googleLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : const Icon(Icons.account_circle_outlined),
                  label: const Text('Google se login karo'),
                ),
                if (_googleMessage != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _googleMessage!,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF8A4B00),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute<void>(
                        builder: (_) => MainShell(state: widget.state),
                      ),
                      (Route<dynamic> r) => false,
                    );
                  },
                  child: const Text('Demo dashboard dekho'),
                ),
                const SizedBox(height: 14),
                // Backend jodne ki setting login se pehle bhi milni chahiye,
                // warna phone par pehla login hi demo mein chala jayega.
                OutlinedButton.icon(
                  onPressed: () => showBackendSettings(context, widget.state),
                  icon: const Icon(Icons.dns_outlined),
                  label: const Text('Backend Server Setting (computer ka IP)'),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Demo login: supplier number 9811111111, OTP 123456. '
                  'Backend connect na ho to app DEMO MODE mein chalegi aur '
                  'upar banner dikhega.',
                  style: TextStyle(color: AppColors.textGrey, fontSize: 12),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Supplier account admin approval ka wait kar raha hai. App mein
/// pehle se koi pending-approval handling nahi thi, isliye pending
/// supplier ko orders wali main screen mein ghusane ke bajaye yahi
/// screen dikhti hai — orders tabhi milenge jab admin approve karega.
class ApprovalPendingScreen extends StatelessWidget {
  final SupplierState state;
  const ApprovalPendingScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ResponsiveBody(
          maxWidth: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(height: 28),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                  decoration: BoxDecoration(
                    color: AppColors.logoNavy,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Center(
                    child: SupplierLogoBadge(maxWidth: 220),
                  ),
                ),
                const SizedBox(height: 32),
                const Icon(
                  Icons.hourglass_top_outlined,
                  size: 44,
                  color: AppColors.orange,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Approval pending hai',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  approvalPendingMessage,
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontSize: 16,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 32),
                OutlinedButton(
                  onPressed: () {
                    state.logout();
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute<void>(
                        builder: (_) => LoginScreen(state: state),
                      ),
                      (Route<dynamic> r) => false,
                    );
                  },
                  child: const Text('Login screen par wapas jao'),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class OtpScreen extends StatefulWidget {
  final SupplierState state;
  final String phone;

  /// OTP backend se gaya tha ya backend band tha (demo).
  final bool backendReachable;
  const OtpScreen({
    super.key,
    required this.state,
    required this.phone,
    this.backendReachable = false,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  static const int _otpLength = 6;
  static const int _resendSeconds = 30;

  final List<TextEditingController> _boxes =
      List<TextEditingController>.generate(
          _otpLength, (_) => TextEditingController());
  late final List<FocusNode> _focusNodes;
  bool _loading = false;
  String? _error;
  int _secondsLeft = _resendSeconds;
  Timer? _resendTimer;

  String get _otpCode => _boxes.map((TextEditingController c) => c.text).join();

  @override
  void initState() {
    super.initState();
    _focusNodes = List<FocusNode>.generate(_otpLength, (int i) {
      return FocusNode(
        onKeyEvent: (FocusNode node, KeyEvent event) {
          // Khaali box par backspace: peeche wale box par jao aur
          // uska digit mita do.
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.backspace &&
              _boxes[i].text.isEmpty &&
              i > 0) {
            _boxes[i - 1].clear();
            _focusNodes[i - 1].requestFocus();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
      );
    });
    _startResendTimer();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (final TextEditingController c in _boxes) {
      c.dispose();
    }
    for (final FocusNode f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    _secondsLeft = _resendSeconds;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _onBoxChanged(int index, String value) {
    final String digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 1) {
      // Paste kiya gaya poora OTP saare boxes mein baant do.
      for (int i = 0; i < _otpLength; i++) {
        final int pos = index + i;
        if (pos >= _otpLength) break;
        _boxes[pos].text = i < digits.length ? digits[i] : '';
      }
      final int next = (index + digits.length).clamp(0, _otpLength - 1);
      _focusNodes[next].requestFocus();
    } else {
      _boxes[index].text = digits;
      if (digits.isNotEmpty && index < _otpLength - 1) {
        _focusNodes[index + 1].requestFocus();
      }
    }
    if (_error != null) setState(() => _error = null);
    // 6 digit poore hote hi khud verify karo.
    if (_otpCode.length == _otpLength) {
      _verify();
    }
  }

  void _showError(String message, {bool clearBoxes = false}) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = message;
      if (clearBoxes) {
        for (final TextEditingController c in _boxes) {
          c.clear();
        }
      }
    });
    if (clearBoxes) _focusNodes.first.requestFocus();
  }

  Future<void> _verify() async {
    if (_loading) return;
    final String otp = _otpCode;
    if (otp.length != _otpLength) {
      setState(() => _error = '6-digit OTP daalo');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    bool live = false;
    try {
      await widget.state.api.verifyOtp(widget.phone, otp);
      live = true;
    } on ApiException catch (e) {
      if (!e.isNetwork) {
        // Backend ne OTP galat bataya — login mat karo, error
        // screen par hi dikhao.
        _showError(e.message, clearBoxes: true);
        return;
      }
      // Backend band hai: demo OTP sirf 123456 chalega.
      if (otp != '123456') {
        _showError(
          'Backend connect nahi hai (demo mode). Demo OTP 123456 daalo.',
          clearBoxes: true,
        );
        return;
      }
      widget.state.api.approvalStatus = null;
    }
    if (!mounted) return;
    if (live && widget.state.api.isApprovalPending) {
      setState(() => _loading = false);
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => ApprovalPendingScreen(state: widget.state),
        ),
        (Route<dynamic> r) => false,
      );
      return;
    }
    if (live) {
      // Login ho gaya: ab live data lao (orders, products, quotes...).
      await widget.state.loadRemote();
    }
    if (!mounted) return;
    setState(() => _loading = false);
    widget.state.updateShop(phoneNumber: widget.phone);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => MainShell(state: widget.state),
      ),
      (Route<dynamic> r) => false,
    );
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0) return;
    setState(() {
      _error = null;
      _startResendTimer();
    });
    String message = 'OTP dobara bhej diya gaya';
    try {
      await widget.state.api.requestOtp(widget.phone);
    } on ApiException catch (e) {
      message = e.isNetwork
          ? 'Backend connect nahi hai — demo OTP 123456 use karo'
          : e.message;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('OTP Verify')),
      body: SafeArea(
        child: ResponsiveBody(
          maxWidth: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(height: 24),
                Text(
                  '+91 ${widget.phone} par bheja gaya OTP daalo',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                if (!widget.backendReachable) ...<Widget>[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Backend connect nahi hua — ye DEMO MODE hai. '
                      'Demo OTP 123456 daalo, ya peeche jaakar Backend '
                      'Server Setting mein computer ka IP daalo.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF8A4B00),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Row(
                  children: <Widget>[
                    for (int i = 0; i < _otpLength; i++) ...<Widget>[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          key: ValueKey<String>('otp-box-$i'),
                          controller: _boxes[i],
                          focusNode: _focusNodes[i],
                          autofocus: i == 0,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          autofillHints: i == 0
                              ? const <String>[AutofillHints.oneTimeCode]
                              : null,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                          inputFormatters: <TextInputFormatter>[
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            counterText: '',
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 0, vertical: 14),
                          ),
                          onChanged: (String v) => _onBoxChanged(i, v),
                        ),
                      ),
                    ],
                  ],
                ),
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDECEA),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB3261E),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Verify & Open Dashboard',
                  loading: _loading,
                  onPressed: _verify,
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: _secondsLeft > 0 ? null : _resend,
                    child: Text(
                      _secondsLeft > 0
                          ? 'OTP dobara bhejo (${_secondsLeft}s)'
                          : 'OTP dobara bhejo',
                    ),
                  ),
                ),
                const Text(
                  'Demo OTP: 123456',
                  style: TextStyle(color: AppColors.textGrey, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
