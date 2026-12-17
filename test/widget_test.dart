import 'package:flutter_test/flutter_test.dart';

import 'package:acesso_mais/models/avaliacao.dart';
import 'package:acesso_mais/models/consolidacao.dart';
import 'package:acesso_mais/models/local.dart';

const _rampa = 'entrada';

Avaliacao _voto(Status s) => Avaliacao(
  localId: 'x',
  nome: null,
  comentario: '',
  respostas: {_rampa: s},
  contato: null,
  data: DateTime(2026),
);

List<Avaliacao> _votos(int sim, int nao) => [
  for (var i = 0; i < sim; i++) _voto(Status.sim),
  for (var i = 0; i < nao; i++) _voto(Status.nao),
];

Local _local(Status google) => Local(
  id: 'x',
  nome: 'Lugar',
  categoria: 'Outro',
  bairro: '',
  recursos: [Recurso(_rampa, 'Rampa', google)],
);

void main() {
  group('consolidarItem', () {
    test('sem dados fica sem informação', () {
      final i = consolidarItem(
        const Recurso(_rampa, 'Rampa', Status.desconhecido),
        [],
      );
      expect(i.status, Status.desconhecido);
      expect(i.nota, isNull);
    });

    test('3 votos iguais confirmam quando o Google não sabe', () {
      final i = consolidarItem(
        const Recurso(_rampa, 'Rampa', Status.desconhecido),
        _votos(3, 0),
      );
      expect(i.status, Status.sim);
      expect(i.origem, 'Comunidade (3 avaliações)');
    });

    test('2 votos ainda não confirmam', () {
      final i = consolidarItem(
        const Recurso(_rampa, 'Rampa', Status.desconhecido),
        _votos(2, 0),
      );
      expect(i.status, Status.desconhecido);
      expect(i.nota, contains('faltam 1'));
    });

    test('menos de 75% de acordo fica divergente', () {
      final i = consolidarItem(
        const Recurso(_rampa, 'Rampa', Status.desconhecido),
        _votos(3, 2),
      );
      expect(i.status, Status.desconhecido);
      expect(i.divergente, isTrue);
    });

    test('Google vale, mas mostra quando a comunidade discorda', () {
      final i = consolidarItem(
        const Recurso(_rampa, 'Rampa', Status.sim),
        _votos(0, 3),
      );
      expect(i.status, Status.sim);
      expect(i.divergente, isTrue);
      expect(i.nota, contains('discorda'));
    });
  });

  group('localConsolidado', () {
    test('o resumo da lista conta o que a comunidade confirmou', () {
      final original = _local(Status.desconhecido);
      expect(original.confirmadosPara({}), 0);

      final resumo = localConsolidado(original, _votos(3, 0));
      expect(resumo.confirmadosPara({}), 1);
      expect(resumo.temInfoPara({}), isTrue);
      // O local original não muda.
      expect(original.recursos.single.status, Status.desconhecido);
    });
  });

  group('códigos dos itens', () {
    test('avaliação antiga (salva pelo nome) é lida pelo código', () {
      final a = Avaliacao.fromJson({
        'localId': 'x',
        'respostas': {'Entrada sem degraus ou com rampa': 'sim'},
        'data': '2026-01-01T00:00:00',
      });
      expect(a.respostas, {'entrada': Status.sim});
    });

    test('nome e código de cada item são únicos', () {
      final ids = itensAcessibilidade.map((i) => i.id).toSet();
      final nomes = itensAcessibilidade.map((i) => i.nome).toSet();
      expect(ids.length, itensAcessibilidade.length);
      expect(nomes.length, itensAcessibilidade.length);
    });

    test('Local.fromGoogle usa os dados do Google pelo código', () {
      final l = Local.fromGoogle({
        'id': 'abc',
        'nome': 'Lugar',
        'acessibilidade': {'wheelchairAccessibleRestroom': false},
      });
      expect(
        l.recursos.firstWhere((r) => r.id == 'banheiro').status,
        Status.nao,
      );
      expect(l.recursos.length, itensAcessibilidade.length);
    });
  });
}
