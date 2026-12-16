import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/avaliacao.dart';

class AvaliacoesRepository {
  static const _chave = 'avaliacoes_v1';

  Future<List<Avaliacao>> _todas() async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_chave);
    if (texto == null) return [];
    final lista = jsonDecode(texto) as List;
    return lista
        .map((e) => Avaliacao.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Avaliacao>> doLocal(String localId) async {
    final todas = await _todas();
    final doLocal = todas.where((a) => a.localId == localId).toList();
    doLocal.sort((a, b) => b.data.compareTo(a.data));
    return doLocal;
  }

  Future<void> adicionar(Avaliacao avaliacao) async {
    final prefs = await SharedPreferences.getInstance();
    final todas = await _todas();
    todas.add(avaliacao);
    await prefs.setString(
      _chave,
      jsonEncode(todas.map((e) => e.toJson()).toList()),
    );
  }
}