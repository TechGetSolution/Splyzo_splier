import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api_service.dart';
import 'app_state.dart';
import 'shell.dart';
import 'theme.dart';
import 'widgets.dart';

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
  const LoginScreen({super.key, required this.state});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _phone = TextEditingController();
  bool _loading = false;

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
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _otp = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _otp.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    final String otp = _otp.text.trim();
    bool live = false;
    try {
      await widget.state.api.verifyOtp(widget.phone, otp);
      live = true;
    } on ApiException catch (e) {
      if (!e.isNetwork) {
        // Backend ne OTP galat bataya — login mat karo, error dikhao.
        if (!mounted) return;
        setState(() => _loading = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
        return;
      }
      // Backend band hai: demo OTP sirf 123456 chalega.
      if (otp != '123456') {
        if (!mounted) return;
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Backend connect nahi hai (demo mode). Demo OTP 123456 daalo.'),
          ),
        );
        return;
      }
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
                Form(
                  key: _formKey,
                  child: TextFormField(
                    controller: _otp,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 8,
                    ),
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      hintText: '------',
                      counterText: '',
                    ),
                    validator: (String? v) {
                      if (v == null || v.trim().length != 6) {
                        return '6-digit OTP daalo';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Verify & Open Dashboard',
                  loading: _loading,
                  onPressed: _verify,
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: _resend,
                    child: const Text('OTP dobara bhejo'),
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
