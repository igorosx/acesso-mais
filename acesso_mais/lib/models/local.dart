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
  final String bairro;
  final String telefone; // formato internacional, só números: 5531999999999
  final List<Recurso> recursos;

  const Local({
    required this.id,
    required this.nome,
    required this.categoria,
    required this.bairro,
    required this.telefone,
    required this.recursos,
  });

  int get confirmados => recursos.where((r) => r.status == Status.sim).length;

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