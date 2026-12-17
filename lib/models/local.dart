import 'perfil.dart';

enum Status { sim, nao, desconhecido }

class Recurso {
  /// Código fixo do item. É o que fica salvo nas avaliações, então
  /// NUNCA mude o código de um item que já existe; o nome pode mudar à vontade.
  final String id;
  final String nome;
  final Status status;
  final Set<Perfil> perfis;

  const Recurso(this.id, this.nome, this.status, {this.perfis = const {}});

  /// Sem perfil escolhido, todos os itens valem.
  bool serveA(Set<Perfil> escolhidos) =>
      escolhidos.isEmpty || perfis.any(escolhidos.contains);

  /// Mesmo item com outro status.
  Recurso comStatus(Status novo) => Recurso(id, nome, novo, perfis: perfis);
}

/// Um item da lista de acessibilidade, ainda sem status.
class ItemAcessibilidade {
  final String id;
  final String nome;

  /// Campo do Google (accessibilityOptions) que responde este item, se houver.
  final String? campoGoogle;
  final Set<Perfil> perfis;

  const ItemAcessibilidade(this.id, this.nome, this.perfis, [this.campoGoogle]);
}

/// Todos os itens que o app pergunta, na ordem em que aparecem.
const itensAcessibilidade = <ItemAcessibilidade>[
  // Mobilidade (dados do Google, quando existem)
  ItemAcessibilidade('entrada', 'Entrada sem degraus ou com rampa', {
    Perfil.mobilidade,
  }, 'wheelchairAccessibleEntrance'),
  ItemAcessibilidade('estacionamento', 'Vaga de estacionamento reservada', {
    Perfil.mobilidade,
  }, 'wheelchairAccessibleParking'),
  ItemAcessibilidade('banheiro', 'Banheiro adaptado', {
    Perfil.mobilidade,
  }, 'wheelchairAccessibleRestroom'),
  ItemAcessibilidade('assentos', 'Assentos acessíveis para cadeira de rodas', {
    Perfil.mobilidade,
  }, 'wheelchairAccessibleSeating'),
  // Visual
  ItemAcessibilidade('piso_tatil', 'Piso tátil', {Perfil.visual}),
  ItemAcessibilidade(
    'informacao_acessivel',
    'Cardápio ou informações em formato acessível',
    {Perfil.visual},
  ),
  ItemAcessibilidade('cao_guia', 'Aceita cão-guia', {Perfil.visual}),
  // Auditiva
  ItemAcessibilidade('libras', 'Atendimento em Libras', {Perfil.auditiva}),
  ItemAcessibilidade(
    'atendimento_escrito',
    'Atendimento por escrito ou informações visuais, não só por voz',
    {Perfil.auditiva},
  ),
  // Vários perfis
  ItemAcessibilidade(
    'equipe_preparada',
    'Equipe preparada para atender pessoas com deficiência',
    {Perfil.visual, Perfil.auditiva, Perfil.intelectual, Perfil.autismo},
  ),
  // Intelectual
  ItemAcessibilidade(
    'sinalizacao_clara',
    'Sinalização clara e linguagem simples',
    {Perfil.intelectual},
  ),
  // Autismo e sensorial
  ItemAcessibilidade('pouco_ruido', 'Ambiente com pouco ruído', {
    Perfil.autismo,
  }),
  ItemAcessibilidade('espaco_calmo', 'Espaço calmo ou horário mais tranquilo', {
    Perfil.autismo,
  }),
];

/// Avaliações antigas guardavam o nome do item em vez do código.
/// Converte o nome antigo no código (ou devolve o próprio código).
String idDoItem(String chave) {
  for (final i in itensAcessibilidade) {
    if (i.id == chave || i.nome == chave) return i.id;
  }
  return chave;
}

/// Nome para mostrar de um código salvo numa avaliação.
String nomeDoItem(String id) {
  for (final i in itensAcessibilidade) {
    if (i.id == id) return i.nome;
  }
  return id;
}

class Local {
  final String id;
  final String nome;
  final String categoria;
  final String bairro; // por enquanto guarda o endereço completo
  final List<Recurso> recursos;

  const Local({
    required this.id,
    required this.nome,
    required this.categoria,
    required this.bairro,
    required this.recursos,
  });

  /// Monta um Local a partir de um lugar devolvido pela função buscar-lugares.
  factory Local.fromGoogle(Map<String, dynamic> j) {
    final acc = (j['acessibilidade'] as Map?)?.cast<String, dynamic>() ?? {};

    Status status(String chave) {
      final v = acc[chave];
      if (v == true) return Status.sim;
      if (v == false) return Status.nao;
      return Status.desconhecido;
    }

    return Local(
      id: j['id'] as String,
      nome: (j['nome'] as String?) ?? 'Sem nome',
      categoria: _categoriaDe((j['tipo'] as String?) ?? ''),
      bairro: (j['endereco'] as String?) ?? '',
      recursos: [
        for (final i in itensAcessibilidade)
          Recurso(
            i.id,
            i.nome,
            i.campoGoogle == null
                ? Status.desconhecido
                : status(i.campoGoogle!),
            perfis: i.perfis,
          ),
      ],
    );
  }

  static String _categoriaDe(String tipo) {
    final t = tipo.toLowerCase();
    if (t.contains('park') ||
        t.contains('garden') ||
        t.contains('playground')) {
      return 'Parque';
    }
    if (t.contains('restaurant') ||
        t.contains('cafe') ||
        t.contains('bar') ||
        t.contains('bakery') ||
        t.contains('food')) {
      return 'Restaurante';
    }
    if (t.contains('hotel') ||
        t.contains('lodging') ||
        t.contains('hostel') ||
        t.contains('resort') ||
        t.contains('motel') ||
        t.contains('inn')) {
      return 'Hotel';
    }
    return 'Outro';
  }

  // Itens que interessam ao perfil escolhido, e os demais.
  List<Recurso> relevantes(Set<Perfil> p) =>
      recursos.where((r) => r.serveA(p)).toList();

  List<Recurso> outros(Set<Perfil> p) =>
      recursos.where((r) => !r.serveA(p)).toList();

  int confirmadosPara(Set<Perfil> p) =>
      relevantes(p).where((r) => r.status == Status.sim).length;

  int semInfoPara(Set<Perfil> p) =>
      relevantes(p).where((r) => r.status == Status.desconhecido).length;

  bool temInfoPara(Set<Perfil> p) =>
      relevantes(p).any((r) => r.status != Status.desconhecido);

  /// Mensagem que pergunta só o que ainda não se sabe, para o perfil escolhido.
  String mensagem(Set<Perfil> p) {
    final rel = relevantes(p);
    final pendentes = rel
        .where((r) => r.status == Status.desconhecido)
        .toList();
    final lista = pendentes.isEmpty ? rel : pendentes;
    final itens = lista
        .asMap()
        .entries
        .map((e) => '${e.key + 1}) ${e.value.nome}')
        .join('\n');
    return 'Olá, tudo bem? Pretendo visitar o $nome e gostaria de saber '
        'sobre a acessibilidade do local:\n\n$itens\n\n'
        'Vocês poderiam me informar? Muito obrigado(a)!';
  }

  /// Usa o perfil que a pessoa escolheu no app.
  String get mensagemPronta => mensagem(PerfilService.selecionados.value);

  /// Cópia deste local com outra lista de itens (usada na checklist da comunidade).
  Local comRecursos(List<Recurso> novos) => Local(
    id: id,
    nome: nome,
    categoria: categoria,
    bairro: bairro,
    recursos: novos,
  );
}
