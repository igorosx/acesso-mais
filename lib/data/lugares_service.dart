import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/local.dart';

class LimiteAtingidoException implements Exception {}

enum ContatoEstado { ok, semTelefone, limite, erro }

class ContatoLugar {
  final ContatoEstado estado;
  final String? telefone; // para exibir
  final String? digitos; // só números, com 55 na frente
  final bool whatsapp;

  const ContatoLugar(
    this.estado, {
    this.telefone,
    this.digitos,
    this.whatsapp = false,
  });
}

class LugaresService {
  // Guardam resultados enquanto o app estiver aberto (poupam a cota).
  static final Map<String, List<Local>> _cache = {};
  static final Map<String, ContatoLugar> _cacheContatos = {};

  Future<List<Local>> buscar(String consulta) async {
    final chave = consulta.trim().toLowerCase();
    final guardado = _cache[chave];
    if (guardado != null) return guardado;

    try {
      final resposta = await Supabase.instance.client.functions.invoke(
        'buscar-lugares',
        body: {'consulta': consulta},
      );

      final dados = resposta.data as Map<String, dynamic>;
      final lista = (dados['lugares'] as List?) ?? [];
      final locais = lista
          .map((e) => Local.fromGoogle(e as Map<String, dynamic>))
          .toList();
      _cache[chave] = locais;
      return locais;
    } on FunctionException catch (e) {
      if (e.status == 429) throw LimiteAtingidoException();
      rethrow;
    }
  }

  Future<ContatoLugar> buscarContato(String placeId) async {
    final guardado = _cacheContatos[placeId];
    if (guardado != null) return guardado;

    try {
      final resposta = await Supabase.instance.client.functions.invoke(
        'detalhes-lugar',
        body: {'id': placeId},
      );

      final dados = resposta.data as Map<String, dynamic>;
      final digitos = dados['digitos'] as String?;

      final contato = (digitos == null || digitos.isEmpty)
          ? const ContatoLugar(ContatoEstado.semTelefone)
          : ContatoLugar(
              ContatoEstado.ok,
              telefone: dados['telefone'] as String?,
              digitos: digitos,
              whatsapp: dados['whatsapp'] == true,
            );
      _cacheContatos[placeId] = contato;
      return contato;
    } on FunctionException catch (e) {
      if (e.status == 429) return const ContatoLugar(ContatoEstado.limite);
      return const ContatoLugar(ContatoEstado.erro);
    } catch (_) {
      return const ContatoLugar(ContatoEstado.erro);
    }
  }
}
