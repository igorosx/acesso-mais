import 'package:material_ui/material_ui.dart';

import '../data/avaliacoes_repository.dart';
import '../models/avaliacao.dart';
import '../models/local.dart';
import '../models/perfil.dart';
import '../widgets/botao_voz.dart';

class AvaliarScreen extends StatefulWidget {
  final Local local;
  const AvaliarScreen({super.key, required this.local});

  @override
  State<AvaliarScreen> createState() => _AvaliarScreenState();
}

class _AvaliarScreenState extends State<AvaliarScreen> {
  // Mude para true se quiser EXIGIR o telefone de contato.
  static const bool _contatoObrigatorio = false;

  final _nome = TextEditingController();
  final _comentario = TextEditingController();
  final _contato = TextEditingController();
  late final Map<String, Status> _respostas;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _respostas = {
      for (final r in widget.local.recursos) r.id: Status.desconhecido,
    };
  }

  @override
  void dispose() {
    _nome.dispose();
    _comentario.dispose();
    _contato.dispose();
    super.dispose();
  }

  void _aviso(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _salvar() async {
    final temResposta = _respostas.values.any((s) => s != Status.desconhecido);
    if (!temResposta && _comentario.text.trim().isEmpty) {
      _aviso('Responda ao menos um item ou escreva um comentário.');
      return;
    }
    if (_contatoObrigatorio && _contato.text.trim().isEmpty) {
      _aviso('Informe um telefone de contato.');
      return;
    }

    setState(() => _salvando = true);
    try {
      await AvaliacoesRepository().adicionar(
        Avaliacao(
          localId: widget.local.id,
          nome: _nome.text.trim().isEmpty ? null : _nome.text.trim(),
          comentario: _comentario.text.trim(),
          respostas: Map.of(_respostas),
          contato: _contato.text.trim().isEmpty ? null : _contato.text.trim(),
          data: DateTime.now(),
        ),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _salvando = false);
      _aviso('Não foi possível enviar. Verifique a internet e tente de novo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Avaliar acessibilidade')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            Text(
              widget.local.nome,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            const Text(
              'Responda só o que você sabe. '
              'Itens em "Não sei" são ignorados.',
            ),
            const SizedBox(height: 16),
            ...widget.local.recursos
                .where((r) => r.serveA(PerfilService.selecionados.value))
                .map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.nome,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        SegmentedButton<Status>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: Status.sim,
                              label: Text('Sim'),
                            ),
                            ButtonSegment(
                              value: Status.nao,
                              label: Text('Não'),
                            ),
                            ButtonSegment(
                              value: Status.desconhecido,
                              label: Text('Não sei'),
                            ),
                          ],
                          selected: {_respostas[r.id]!},
                          onSelectionChanged: (s) =>
                              setState(() => _respostas[r.id] = s.first),
                        ),
                      ],
                    ),
                  ),
                ),
            TextField(
              controller: _comentario,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Comentário (opcional)',
                border: const OutlineInputBorder(),
                suffixIcon: BotaoVoz(
                  controller: _comentario,
                  acrescentar: true,
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nome,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Seu nome (opcional)',
                helperText: 'Deixe em branco para avaliar como anônimo.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _contato,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: _contatoObrigatorio
                    ? 'Telefone de contato (privado)'
                    : 'Telefone de contato (opcional, privado)',
                helperText:
                    'Não aparece para outras pessoas. Só a equipe do '
                    'app vê, caso precise confirmar sua avaliação.',
                helperMaxLines: 3,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _salvando ? null : _salvar,
              child: Text(_salvando ? 'Salvando...' : 'Enviar avaliação'),
            ),
          ],
        ),
      ),
    );
  }
}
