import 'perfil.dart';

enum Status { sim, nao, desconhecido }

class Recurso {
  final String nome;
  final Status status;
  final Set<Perfil> perfis;

  const Recurso(this.nome, this.status, {this.perfis = const {}});

  /// Sem perfil escolhido, todos os itens valem.
  bool serveA(Set<Perfil> escolhidos) =>
      escolhidos.isEmpty || perfis.any(escolhidos.contains);
}

class Local {
  final String id;
  final String nome;
  final String categoria;
  final String bairro; // por enquanto guarda o endereço completo
  final String telefone;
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
        // Mobilidade (dados do Google, quando existem)
        Recurso('Entrada sem degraus ou com rampa',
            status('wheelchairAccessibleEntrance'),
            perfis: {Perfil.mobilidade}),
        Recurso('Vaga de estacionamento reservada',
            status('wheelchairAccessibleParking'),
            perfis: {Perfil.mobilidade}),
        Recurso('Banheiro adaptado', status('wheelchairAccessibleRestroom'),
            perfis: {Perfil.mobilidade}),
        Recurso('Assentos acessíveis para cadeira de rodas',
            status('wheelchairAccessibleSeating'),
            perfis: {Perfil.mobilidade}),
        // Visual
        const Recurso('Piso tátil', Status.desconhecido,
            perfis: {Perfil.visual}),
        const Recurso(
            'Cardápio ou informações em formato acessível', Status.desconhecido,
            perfis: {Perfil.visual}),
        const Recurso('Aceita cão-guia', Status.desconhecido,
            perfis: {Perfil.visual}),
        // Auditiva
        const Recurso('Atendimento em Libras', Status.desconhecido,
            perfis: {Perfil.auditiva}),
        const Recurso(
            'Atendimento por escrito ou informações visuais, não só por voz',
            Status.desconhecido,
            perfis: {Perfil.auditiva}),
        // Vários perfis
        const Recurso('Equipe preparada para atender pessoas com deficiência',
            Status.desconhecido,
            perfis: {
              Perfil.visual,
              Perfil.auditiva,
              Perfil.intelectual,
              Perfil.autismo,
            }),
        // Intelectual
        const Recurso('Sinalização clara e linguagem simples',
            Status.desconhecido,
            perfis: {Perfil.intelectual}),
        // Autismo e sensorial
        const Recurso('Ambiente com pouco ruído', Status.desconhecido,
            perfis: {Perfil.autismo}),
        const Recurso('Espaço calmo ou horário mais tranquilo',
            Status.desconhecido,
            perfis: {Perfil.autismo}),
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
    final pendentes =
        rel.where((r) => r.status == Status.desconhecido).toList();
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
        telefone: telefone,
        recursos: novos,
      );}