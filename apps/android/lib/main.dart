import 'package:flutter/material.dart';

import 'screens/products_screen.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ValuaApp());
}

class ValuaApp extends StatelessWidget {
  const ValuaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Valua',
      debugShowCheckedModeBanner: false,
      theme: ValuaTheme.data,
      home: const ProductsScreen(),
    );
  }
}
