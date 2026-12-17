import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/avaliacao.dart';
import '../models/local.dart';
import 'dispositivo.dart';

/// Colunas que o app lê. O código do celular (dispositivo_hash) e o telefone
/// de contato ficam de fora: não devem sair do banco.
const _colunas = 'id, local_id, nome, comentario, respostas, criado_em';

class AvaliacoesRepository {
  final _db = Supabase.instance.client;

  Future<List<Avaliacao>> doLocal(String localId) async {
    final linhas = await _db
        .from('avaliacoes')
        .select(_colunas)
        .eq('local_id', localId)
        .eq('oculta', false)
        .order('criado_em', ascending: false)
        .limit(300);

    return linhas.map<Avaliacao>(_deLinha).toList();
  }

  /// Avaliações de vários locais de uma vez (usado na lista de resultados).
  Future<Map<String, List<Avaliacao>>> doLocais(List<String> ids) async {
    final resultado = <String, List<Avaliacao>>{for (final id in ids) id: []};
    if (ids.isEmpty) return resultado;

    final linhas = await _db
        .from('avaliacoes')
        .select(_colunas)
        .inFilter('local_id', ids)
        .eq('oculta', false)
        .order('criado_em', ascending: false)
        .limit(1000);

    for (final l in linhas) {
      final a = _deLinha(l);
      resultado.putIfAbsent(a.localId, () => []).add(a);
    }
    return resultado;
  }

  Avaliacao _deLinha(Map<String, dynamic> l) {
    final respostas = <String, Status>{};
    ((l['respostas'] as Map?) ?? {}).forEach((k, v) {
      // Ignora valores desconhecidos em vez de quebrar a lista toda.
      final s = Status.values.where((e) => e.name == v);
      if (s.isNotEmpty) respostas[idDoItem(k as String)] = s.first;
    });
    return Avaliacao(
      id: l['id']?.toString(),
      localId: l['local_id'] as String,
      nome: l['nome'] as String?,
      comentario: (l['comentario'] as String?) ?? '',
      respostas: respostas,
      contato: null, // o telefone nunca volta para o app
      data: DateTime.parse(l['criado_em'] as String).toLocal(),
    );
  }

  Future<void> adicionar(Avaliacao a) async {
    final dispositivo = await Dispositivo.id();
    await _db.rpc(
      'enviar_avaliacao',
      params: {
        'p_local_id': a.localId,
        'p_nome': a.nome,
        'p_comentario': a.comentario,
        'p_respostas': a.respostas.map((k, v) => MapEntry(k, v.name)),
        'p_contato': a.contato,
        'p_dispositivo': dispositivo,
      },
    );
  }

  /// motivo: 'ofensivo', 'spam' ou 'falso'
  Future<void> denunciar(String avaliacaoId, String motivo) async {
    final dispositivo = await Dispositivo.id();
    await _db.rpc(
      'denunciar_avaliacao',
      params: {
        'p_avaliacao': avaliacaoId,
        'p_dispositivo': dispositivo,
        'p_motivo': motivo,
      },
    );
  }
}
