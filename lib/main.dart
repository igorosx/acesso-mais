import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/perfil.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://kdwubsxxhlsmwbzoprxc.supabase.co',
    publishableKey: 'sb_publishable_Qx5XsNyMkKUwykehAog8SQ_2bJexzM8',
  );

  await PerfilService.carregar();
  await ConfigTexto.carregar();

  runApp(const AcessoMaisApp());
}

class AcessoMaisApp extends StatelessWidget {
  const AcessoMaisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'É Acessível?',
      debugShowCheckedModeBanner: false,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return ValueListenableBuilder<double>(
          valueListenable: ConfigTexto.fator,
          builder: (context, fator, _) {
            final mq = MediaQuery.of(context);
            final escala = (mq.textScaler.scale(1) * fator).clamp(0.8, 3.0);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(escala.toDouble()),
              ),
              child: child!,
            );
          },
        );
      },
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B5FA5)),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
