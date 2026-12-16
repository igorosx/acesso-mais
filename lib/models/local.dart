enum Status { sim, nao, desconhecido }

class Recurso {
  final String nome;
  final Status status;
  const Recurso(this.nome, this.status);
}

class Local {
  final String id;
  final String nome;
  final String categoria;
  final String bairro; // por enquanto guarda o endereço completo
  final String telefone; // formato internacional, só números
  final List<Recurso> recursos;

  const Local({
    required this.id,
    required this.nome,
    required this.categoria,
    required this.bairro,
    required this.telefone,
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
      telefone: '',
      recursos: [
        Recurso('Entrada sem degraus ou com rampa',
            status('wheelchairAccessibleEntrance')),
        Recurso('Vaga de estacionamento reservada',
            status('wheelchairAccessibleParking')),
        Recurso('Banheiro adaptado', status('wheelchairAccessibleRestroom')),
        Recurso('Assentos acessíveis para cadeira de rodas',
            status('wheelchairAccessibleSeating')),
        const Recurso('Piso tátil', Status.desconhecido),
        const Recurso('Atendimento em Libras', Status.desconhecido),
        const Recurso(
            'Cardápio ou informações em formato acessível', Status.desconhecido),
        const Recurso('Ambiente com pouco ruído', Status.desconhecido),
        const Recurso('Aceita cão-guia', Status.desconhecido),
      ],
    );
  }

  static String _categoriaDe(String tipo) {
    final t = tipo.toLowerCase();
    if (t.contains('park') || t.contains('garden') || t.contains('playground')) {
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

  int get confirmados => recursos.where((r) => r.status == Status.sim).length;

  int get semInformacao =>
      recursos.where((r) => r.status == Status.desconhecido).length;

  bool get temInfo => recursos.any((r) => r.status != Status.desconhecido);

  /// Gera a mensagem pronta perguntando só o que ainda não se sabe.
  String get mensagemPronta {
    final pendentes =
        recursos.where((r) => r.status == Status.desconhecido).toList();
    final lista = pendentes.isEmpty ? recursos : pendentes;
    final itens = lista
        .asMap()
        .entries
        .map((e) => '${e.key + 1}) ${e.value.nome}')
        .join('\n');
    return 'Olá, tudo bem? Pretendo visitar o $nome e gostaria de saber '
        'sobre a acessibilidade do local:\n\n$itens\n\n'
        'Vocês poderiam me informar? Muito obrigado(a)!';
  }
}