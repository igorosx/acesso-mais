import 'local.dart';

class Avaliacao {
  final String? id; // id da avaliação no banco (usado para denunciar)
  final String localId;
  final String? nome;
  final String comentario;
  final Map<String, Status> respostas; // nome do recurso -> sim/não/não sei
  final String? contato; // PRIVADO: nunca mostrar para outros usuários
  final DateTime data;

  const Avaliacao({
    this.id,
    required this.localId,
    required this.nome,
    required this.comentario,
    required this.respostas,
    required this.contato,
    required this.data,
  });

  String get autor =>
      (nome == null || nome!.trim().isEmpty) ? 'Anônimo' : nome!.trim();

  Map<String, dynamic> toJson() => {
        'localId': localId,
        'nome': nome,
        'comentario': comentario,
        'respostas': respostas.map((k, v) => MapEntry(k, v.name)),
        'contato': contato,
        'data': data.toIso8601String(),
      };

  factory Avaliacao.fromJson(Map<String, dynamic> j) => Avaliacao(
        localId: j['localId'] as String,
        nome: j['nome'] as String?,
        comentario: j['comentario'] as String? ?? '',
        respostas: ((j['respostas'] as Map?) ?? {}).map<String, Status>(
          (k, v) => MapEntry(k as String, Status.values.byName(v as String)),
        ),
        contato: j['contato'] as String?,
        data: DateTime.parse(j['data'] as String),
      );
}