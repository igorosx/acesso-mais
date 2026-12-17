import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/avaliacoes_repository.dart';
import '../data/lugares_service.dart';
import '../models/avaliacao.dart';
import '../models/consolidacao.dart';
import '../models/local.dart';
import '../models/perfil.dart';
import '../widgets/seletor_perfil.dart';
import 'avaliar_screen.dart';

class DetalheScreen extends StatefulWidget {
  final Local local;
  const DetalheScreen({super.key, required this.local});

  @override
  State<DetalheScreen> createState() => _DetalheScreenState();
}

class _DetalheScreenState extends State<DetalheScreen> {
  final _repo = AvaliacoesRepository();
  final _lugares = LugaresService();
  late Future<List<Avaliacao>> _avaliacoes;
  List<Avaliacao> _lista = [];

  Local get local => widget.local;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  void _carregar() {
    final futuro = _repo.doLocal(local.id);
    _avaliacoes = futuro;
    futuro
        .then((l) {
          if (mounted) setState(() => _lista = l);
        })
        .catchError((_) {});
  }

  /// Itens da checklist, já juntando o Google com as avaliações.
  List<ItemConsolidado> get _itens => consolidar(local.recursos, _lista);

  /// Cópia do local com os status já consolidados (usada na mensagem pronta).
  Local get _localConsolidado => localConsolidado(local, _lista);

  /// Data da avaliação mais recente que respondeu Sim ou Não a este item.
  DateTime? _ultimaData(String idItem) {
    DateTime? maisRecente;
    for (final a in _lista) {
      final resposta = a.respostas[idItem];
      if (resposta == Status.sim || resposta == Status.nao) {
        if (maisRecente == null || a.data.isAfter(maisRecente)) {
          maisRecente = a.data;
        }
      }
    }
    return maisRecente;
  }

  Future<void> _avaliar() async {
    final salvou = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AvaliarScreen(local: local)),
    );
    if (salvou == true && mounted) {
      setState(_carregar);
    }
  }

  Future<void> _denunciar(Avaliacao a) async {
    final id = a.id;
    if (id == null) return;

    final motivo = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Por que você quer denunciar?',
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.report_outlined),
              title: const Text('Ofensiva ou desrespeitosa'),
              onTap: () => Navigator.pop(sheetContext, 'ofensivo'),
            ),
            ListTile(
              leading: const Icon(Icons.campaign_outlined),
              title: const Text('Spam ou propaganda'),
              onTap: () => Navigator.pop(sheetContext, 'spam'),
            ),
            ListTile(
              leading: const Icon(Icons.error_outline),
              title: const Text('Informação falsa'),
              onTap: () => Navigator.pop(sheetContext, 'falso'),
            ),
          ],
        ),
      ),
    );

    if (motivo == null || !mounted) return;

    try {
      await _repo.denunciar(id, motivo);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Denúncia enviada. Obrigado!')),
      );
      setState(_carregar);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível enviar a denúncia agora.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(local.nome)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '${local.categoria} · ${local.bairro}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            ValueListenableBuilder<Set<Perfil>>(
              valueListenable: PerfilService.selecionados,
              builder: (context, perfis, _) => _checklist(context, perfis),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => _abrirMensagem(context),
              icon: const Icon(Icons.chat_outlined),
              label: const Text('Perguntar ao estabelecimento'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _avaliar,
              icon: const Icon(Icons.rate_review_outlined),
              label: const Text('Avaliar este local'),
            ),
            const SizedBox(height: 24),
            Text('Avaliações', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            FutureBuilder<List<Avaliacao>>(
              future: _avaliacoes,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return const Text(
                    'Não foi possível carregar as avaliações. Verifique a internet.',
                  );
                }
                final lista = snap.data ?? [];
                if (lista.isEmpty) {
                  return const Text(
                    'Ainda não há avaliações. Seja a primeira pessoa a avaliar!',
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: lista.map(_cartaoAvaliacao).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _checklist(BuildContext context, Set<Perfil> perfis) {
    final itens = _itens;
    final relevantes = itens.where((i) => i.recurso.serveA(perfis)).toList();
    final outros = itens.where((i) => !i.recurso.serveA(perfis)).toList();
    final temPendente = relevantes.any((i) => i.status == Status.desconhecido);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                perfis.isEmpty ? 'Acessibilidade' : 'Para o seu perfil',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton(
              onPressed: () => mostrarSeletorPerfil(context),
              child: Text(
                perfis.isEmpty ? 'Escolher perfil' : 'Alterar perfil',
              ),
            ),
          ],
        ),
        if (perfis.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(perfis.map((p) => p.nome).join(', ')),
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            'Sim ou Não vêm do Google ou de $minimoConfirmacao ou mais '
            'avaliações que concordam.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'Informação colaborativa, não é laudo técnico. '
            'Confirme com o estabelecimento antes de ir.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        ...relevantes.map(_linhaItem),
        if (temPendente)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Alguns itens ainda não foram confirmados. '
              'Você pode perguntar direto ao estabelecimento.',
            ),
          ),
        if (outros.isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text('Outros itens de acessibilidade (${outros.length})'),
            children: outros.map(_linhaItem).toList(),
          ),
      ],
    );
  }

  String _formatarData(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';

  Widget _cartaoAvaliacao(Avaliacao a) {
    final sim = a.respostas.entries
        .where((e) => e.value == Status.sim)
        .map((e) => nomeDoItem(e.key))
        .toList();
    final nao = a.respostas.entries
        .where((e) => e.value == Status.nao)
        .map((e) => nomeDoItem(e.key))
        .toList();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${a.autor} · ${_formatarData(a.data)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (sim.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Tem: ${sim.join(', ')}'),
            ],
            if (nao.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Não tem: ${nao.join(', ')}'),
            ],
            if (a.comentario.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(a.comentario),
            ],
            if (a.id != null)
              Align(
                alignment: Alignment.centerRight,
                child: Semantics(
                  label: 'Denunciar avaliação de ${a.autor}',
                  button: true,
                  excludeSemantics: true,
                  child: TextButton.icon(
                    onPressed: () => _denunciar(a),
                    icon: const Icon(Icons.flag_outlined),
                    label: const Text('Denunciar'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _linhaItem(ItemConsolidado i) {
    final IconData icone;
    final Color cor;
    final String texto;

    if (i.divergente && i.status == Status.desconhecido) {
      icone = Icons.warning_amber;
      cor = Colors.deepOrange.shade700;
      texto = 'Divergente';
    } else if (i.status == Status.sim) {
      icone = Icons.check_circle;
      cor = Colors.green.shade700;
      texto = 'Sim';
    } else if (i.status == Status.nao) {
      icone = Icons.cancel;
      cor = Colors.red.shade700;
      texto = 'Não';
    } else {
      icone = Icons.help;
      cor = Colors.orange.shade800;
      texto = 'Sem informação';
    }

    final ultima = _ultimaData(i.recurso.id);

    final partes = <String>[
      if (i.origem.isNotEmpty) 'Fonte: ${i.origem}',
      if (i.nota != null) i.nota!,
      if (ultima != null) 'Última avaliação: ${_formatarData(ultima)}',
    ];

    return Semantics(
      label:
          '${i.recurso.nome}: $texto'
          '${partes.isEmpty ? '' : '. ${partes.join('. ')}'}',
      excludeSemantics: true,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icone, color: cor),
        title: Text(i.recurso.nome),
        subtitle: partes.isEmpty ? null : Text(partes.join(' · ')),
        trailing: Text(
          texto,
          style: TextStyle(color: cor, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  void _abrirMensagem(BuildContext context) {
    // O telefone só é pedido ao Google agora, quando a pessoa toca no botão.
    final futuro = _lugares.buscarContato(local.id);
    // A mensagem já considera o que a comunidade confirmou.
    final mensagem = _localConsolidado.mensagemPronta;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            16 + MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mensagem pronta',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                SelectableText(mensagem),
                const SizedBox(height: 16),
                FutureBuilder<ContatoLugar>(
                  future: futuro,
                  builder: (_, snap) =>
                      _acoesContato(sheetContext, snap, mensagem),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _textoAviso(bool carregando, ContatoLugar? c) {
    if (carregando) return 'Buscando o telefone do local...';
    if (c == null || c.estado == ContatoEstado.erro) {
      return 'Não foi possível buscar o telefone agora. '
          'Você pode copiar a mensagem.';
    }
    if (c.estado == ContatoEstado.limite) {
      return 'O limite diário de consultas de telefone foi atingido. '
          'Tente de novo amanhã ou copie a mensagem.';
    }
    if (c.estado == ContatoEstado.semTelefone) {
      return 'Este local não informa telefone. Você pode copiar a mensagem.';
    }
    if (!c.whatsapp) {
      return 'Telefone: ${c.telefone ?? ''}. Parece ser um número fixo, '
          'então o WhatsApp não está disponível.';
    }
    return 'Telefone: ${c.telefone ?? ''}';
  }

  Widget _acoesContato(
    BuildContext sheetContext,
    AsyncSnapshot<ContatoLugar> snap,
    String mensagem,
  ) {
    final carregando = snap.connectionState != ConnectionState.done;
    final c = snap.data;

    final botoes = <Widget>[];

    if (c != null && c.estado == ContatoEstado.ok) {
      final digitos = c.digitos ?? '';
      if (c.whatsapp) {
        botoes.add(
          FilledButton.icon(
            onPressed: () => _abrir(
              sheetContext,
              Uri.parse(
                'https://wa.me/$digitos'
                '?text=${Uri.encodeComponent(mensagem)}',
              ),
            ),
            icon: const Icon(Icons.send),
            label: const Text('WhatsApp'),
          ),
        );
      }
      botoes.add(
        OutlinedButton.icon(
          onPressed: () =>
              _abrir(sheetContext, Uri(scheme: 'tel', path: '+$digitos')),
          icon: const Icon(Icons.phone),
          label: const Text('Ligar'),
        ),
      );
    }

    botoes.add(
      OutlinedButton.icon(
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: mensagem));
          if (sheetContext.mounted) {
            ScaffoldMessenger.of(
              sheetContext,
            ).showSnackBar(const SnackBar(content: Text('Mensagem copiada.')));
          }
        },
        icon: const Icon(Icons.copy),
        label: const Text('Copiar'),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_textoAviso(carregando, c)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: botoes),
      ],
    );
  }

  Future<void> _abrir(BuildContext context, Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o aplicativo.')),
      );
    }
  }
}
