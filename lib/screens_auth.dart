import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_state.dart';
import 'shell.dart';
import 'theme.dart';
import 'widgets.dart';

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
    widget.state.loadRemote();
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
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[AppColors.navyDark, AppColors.navy],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: const <Widget>[
                  Icon(Icons.apartment, size: 44, color: AppColors.orange),
                  SizedBox(width: 6),
                  Text(
                    'Splyzo',
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  Icon(Icons.location_on,
                      size: 30, color: AppColors.orange),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
    try {
      await widget.state.api.requestOtp(phone);
    } catch (_) {
      // Demo mode: backend band hai to bhi OTP screen khulegi.
    }
    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OtpScreen(state: widget.state, phone: phone),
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
                const SizedBox(height: 48),
                Row(
                  children: const <Widget>[
                    Icon(Icons.apartment,
                        size: 34, color: AppColors.orange),
                    SizedBox(width: 6),
                    Text(
                      'Splyzo',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: AppColors.navy,
                      ),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Supplier',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.orange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const Text(
                  'Supplier Login',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: AppColors.navy,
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
                      hintText: '98765 43210',
                      prefixText: '+91 ',
                      prefixIcon: Icon(Icons.phone_android_outlined),
                      counterText: '',
                    ),
                    validator: (String? v) {
                      if (v == null || v.trim().length != 10) {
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
                const SizedBox(height: 20),
                const Text(
                  'Demo mode: OTP screen par koi bhi 6-digit OTP chalega (example 123456).',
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

class OtpScreen extends StatefulWidget {
  final SupplierState state;
  final String phone;
  const OtpScreen({super.key, required this.state, required this.phone});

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
    try {
      await widget.state.api.verifyOtp(widget.phone, _otp.text.trim());
    } catch (_) {
      // Demo fallback: 6-digit OTP accept ho jayega.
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
    try {
      await widget.state.api.requestOtp(widget.phone);
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('OTP dobara bhej diya gaya')),
    );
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
                  'Demo OTP: 123456 (koi bhi 6 digit chalega)',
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
