import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() => runApp(const AcessoMaisApp());

class AcessoMaisApp extends StatelessWidget {
  const AcessoMaisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'É Acessível?',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B5FA5)),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}