import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens_auth.dart';
import 'theme.dart';

void main() {
  runApp(const SplyzoSupplierApp());
}

class SplyzoSupplierApp extends StatefulWidget {
  const SplyzoSupplierApp({super.key});

  @override
  State<SplyzoSupplierApp> createState() => _SplyzoSupplierAppState();
}

class _SplyzoSupplierAppState extends State<SplyzoSupplierApp> {
  final SupplierState _state = SupplierState();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Splyzo Supplier',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: SplashScreen(state: _state),
    );
  }
}
