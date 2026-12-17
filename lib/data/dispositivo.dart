import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Código aleatório deste celular, usado só para limitar uma avaliação
/// por local. Não identifica a pessoa.
class Dispositivo {
  static const _chave = 'dispositivo_id_v1';
  static String? _id;

  static Future<String> id() async {
    final guardadoEmMemoria = _id;
    if (guardadoEmMemoria != null) return guardadoEmMemoria;

    final prefs = await SharedPreferences.getInstance();
    var guardado = prefs.getString(_chave);
    if (guardado == null) {
      final r = Random.secure();
      guardado = List.generate(
        32,
        (_) => r.nextInt(16).toRadixString(16),
      ).join();
      await prefs.setString(_chave, guardado);
    }
    _id = guardado;
    return guardado;
  }
}
