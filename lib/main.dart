import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/home_screen.dart';
import 'models/perfil.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://kdwubsxxhlsmwbzoprxc.supabase.co',
    anonKey: 'sb_publishable_Qx5XsNyMkKUwykehAog8SQ_2bJexzM8',
  );
  await PerfilService.carregar();
  runApp(const AcessoMaisApp());
}

class AcessoMaisApp extends StatelessWidget {
  const AcessoMaisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Acesso+',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B5FA5)),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}