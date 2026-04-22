import 'package:flutter/material.dart';
import 'screens/login_screen.dart';

// Global navigator key — used by ApiService to redirect to login on token expiry
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() {
  runApp(const TouchGrassApp());
}

class TouchGrassApp extends StatelessWidget {
  const TouchGrassApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TouchGrass',
      navigatorKey: navigatorKey,
      theme: ThemeData(primarySwatch: Colors.green),
      home: const LoginScreen(),
    );
  }
}
