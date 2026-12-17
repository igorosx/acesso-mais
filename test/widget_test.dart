import 'package:flutter_test/flutter_test.dart';

import 'package:acesso_mais/models/avaliacao.dart';
import 'package:acesso_mais/models/consolidacao.dart';
import 'package:acesso_mais/models/local.dart';

const _rampa = 'Entrada sem degraus ou com rampa';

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
  telefone: '',
  recursos: [Recurso(_rampa, google)],
);

void main() {
  group('consolidarItem', () {
    test('sem dados fica sem informação', () {
      final i = consolidarItem(const Recurso(_rampa, Status.desconhecido), []);
      expect(i.status, Status.desconhecido);
      expect(i.nota, isNull);
    });

    test('3 votos iguais confirmam quando o Google não sabe', () {
      final i = consolidarItem(
        const Recurso(_rampa, Status.desconhecido),
        _votos(3, 0),
      );
      expect(i.status, Status.sim);
      expect(i.origem, 'Comunidade (3 avaliações)');
    });

    test('2 votos ainda não confirmam', () {
      final i = consolidarItem(
        const Recurso(_rampa, Status.desconhecido),
        _votos(2, 0),
      );
      expect(i.status, Status.desconhecido);
      expect(i.nota, contains('faltam 1'));
    });

    test('menos de 75% de acordo fica divergente', () {
      final i = consolidarItem(
        const Recurso(_rampa, Status.desconhecido),
        _votos(3, 2),
      );
      expect(i.status, Status.desconhecido);
      expect(i.divergente, isTrue);
    });

    test('Google vale, mas mostra quando a comunidade discorda', () {
      final i = consolidarItem(const Recurso(_rampa, Status.sim), _votos(0, 3));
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
}
