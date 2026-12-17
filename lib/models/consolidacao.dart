import 'avaliacao.dart';
import 'local.dart';

/// Quantas avaliações iguais são necessárias para confirmar um item.
const int minimoConfirmacao = 3;

/// Parte das avaliações que precisa concordar (75%).
const double fracaoConsenso = 0.75;

class ItemConsolidado {
  final Recurso recurso;
  final Status status;
  final String origem;
  final String? nota;
  final bool divergente;

  const ItemConsolidado(
    this.recurso,
    this.status,
    this.origem, {
    this.nota,
    this.divergente = false,
  });
}

List<ItemConsolidado> consolidar(
  List<Recurso> recursos,
  List<Avaliacao> avaliacoes,
) => recursos.map((r) => consolidarItem(r, avaliacoes)).toList();

String _avaliacoesTexto(int n) => n == 1 ? '1 avaliação' : '$n avaliações';

ItemConsolidado consolidarItem(Recurso r, List<Avaliacao> avaliacoes) {
  var sim = 0;
  var nao = 0;
  for (final a in avaliacoes) {
    final s = a.respostas[r.nome];
    if (s == Status.sim) sim++;
    if (s == Status.nao) nao++;
  }
  final total = sim + nao;

  // Consenso da comunidade: pelo menos 3 votos e 75% de concordância.
  Status? consenso;
  if (total >= minimoConfirmacao) {
    if (sim >= minimoConfirmacao && sim / total >= fracaoConsenso) {
      consenso = Status.sim;
    } else if (nao >= minimoConfirmacao && nao / total >= fracaoConsenso) {
      consenso = Status.nao;
    }
  }

  final google = r.status;

  // O Google já tem uma resposta.
  if (google != Status.desconhecido) {
    if (consenso != null && consenso != google) {
      final lado = consenso == Status.sim ? 'Sim' : 'Não';
      return ItemConsolidado(
        r,
        google,
        'Google',
        nota: 'A comunidade (${_avaliacoesTexto(total)}) discorda: $lado',
        divergente: true,
      );
    }
    return ItemConsolidado(
      r,
      google,
      consenso == google ? 'Google e comunidade' : 'Google',
    );
  }

  // O Google não tem dado.
  if (consenso != null) {
    return ItemConsolidado(
      r,
      consenso,
      'Comunidade (${_avaliacoesTexto(total)})',
    );
  }
  if (sim > 0 && nao > 0) {
    return ItemConsolidado(
      r,
      Status.desconhecido,
      '',
      nota: 'Opiniões divergentes ($sim Sim, $nao Não)',
      divergente: true,
    );
  }
  if (total > 0) {
    final lado = sim > 0 ? 'Sim' : 'Não';
    final verbo = total == 1 ? 'indica' : 'indicam';
    return ItemConsolidado(
      r,
      Status.desconhecido,
      '',
      nota:
          '${_avaliacoesTexto(total)} $verbo $lado; '
          'faltam ${minimoConfirmacao - total} para confirmar',
    );
  }
  return ItemConsolidado(r, Status.desconhecido, '');
}

/// Cópia do local com cada item já trocado pelo resultado consolidado
/// (Google + comunidade). É o que a lista de resultados e a mensagem pronta usam.
Local localConsolidado(Local local, List<Avaliacao> avaliacoes) =>
    local.comRecursos(
      consolidar(local.recursos, avaliacoes)
          .map(
            (i) => Recurso(i.recurso.nome, i.status, perfis: i.recurso.perfis),
          )
          .toList(),
    );
