import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/avaliacao.dart';
import '../models/local.dart';
import 'dispositivo.dart';

class AvaliacoesRepository {
  final _db = Supabase.instance.client;

  Future<List<Avaliacao>> doLocal(String localId) async {
    final linhas = await _db
        .from('avaliacoes')
        .select()
        .eq('local_id', localId)
        .eq('oculta', false)
        .order('criado_em', ascending: false)
        .limit(300);

    return linhas.map<Avaliacao>((l) {
      final respostas = ((l['respostas'] as Map?) ?? {}).map<String, Status>(
        (k, v) => MapEntry(k as String, Status.values.byName(v as String)),
      );
      return Avaliacao(
        id: l['id']?.toString(),
        localId: l['local_id'] as String,
        nome: l['nome'] as String?,
        comentario: (l['comentario'] as String?) ?? '',
        respostas: respostas,
        contato: null, // o telefone nunca volta para o app
        data: DateTime.parse(l['criado_em'] as String).toLocal(),
      );
    }).toList();
  }

  Future<void> adicionar(Avaliacao a) async {
    final dispositivo = await Dispositivo.id();
    await _db.rpc('enviar_avaliacao', params: {
      'p_local_id': a.localId,
      'p_nome': a.nome,
      'p_comentario': a.comentario,
      'p_respostas': a.respostas.map((k, v) => MapEntry(k, v.name)),
      'p_contato': a.contato,
      'p_dispositivo': dispositivo,
    });
  }

  /// motivo: 'ofensivo', 'spam' ou 'falso'
  Future<void> denunciar(String avaliacaoId, String motivo) async {
    final dispositivo = await Dispositivo.id();
    await _db.rpc('denunciar_avaliacao', params: {
      'p_avaliacao': avaliacaoId,
      'p_dispositivo': dispositivo,
      'p_motivo': motivo,
    });
  }
}