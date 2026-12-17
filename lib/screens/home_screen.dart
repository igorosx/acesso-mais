import 'package:material_ui/material_ui.dart';

import '../data/avaliacoes_repository.dart';
import '../data/lugares_service.dart';
import '../models/avaliacao.dart';
import '../models/consolidacao.dart';
import '../models/local.dart';
import '../models/perfil.dart';
import '../widgets/seletor_perfil.dart';
import 'detalhe_screen.dart';
import '../widgets/botao_voz.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _servico = LugaresService();
  final _avaliacoes = AvaliacoesRepository();
  final _controller = TextEditingController();

  List<Local> _resultados = []; // dados do Google, sem mexer
  Map<String, List<Avaliacao>> _comunidade = {}; // avaliações por local
  String _categoria = 'Todos';
  bool _carregando = false;
  bool _buscou = false;
  String? _erro;

  static const _categorias = [
    'Todos',
    'Parque',
    'Restaurante',
    'Hotel',
    'Outro',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    final texto = _controller.text.trim();
    if (texto.length < 2) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _carregando = true;
      _erro = null;
      _buscou = true;
      _categoria = 'Todos';
    });

    try {
      final lista = await _servico.buscar(texto);
      if (!mounted) return;
      setState(() {
        _resultados = lista;
        _comunidade = {};
        _carregando = false;
      });
      await _carregarComunidade(lista);
    } on LimiteAtingidoException {
      if (!mounted) return;
      setState(() {
        _erro =
            'As buscas de novos lugares atingiram o limite de hoje. '
            'Tente de novo amanhã.';
        _carregando = false;
      });
    } catch (e) {
      debugPrint('Erro na busca: $e');
      if (!mounted) return;
      setState(() {
        _erro =
            'Não foi possível buscar agora. '
            'Verifique a internet e tente de novo.';
        _carregando = false;
      });
    }
  }

  /// Busca as avaliações da comunidade dos locais da lista, para que os
  /// cartões mostrem o mesmo resultado da tela do local.
  /// Se falhar, os cartões continuam só com os dados do Google.
  Future<void> _carregarComunidade(List<Local> lista) async {
    try {
      final porLocal = await _avaliacoes.doLocais(
        lista.map((l) => l.id).toList(),
      );
      if (!mounted || !identical(_resultados, lista)) return;
      setState(() => _comunidade = porLocal);
    } catch (e) {
      debugPrint('Erro ao carregar avaliações da lista: $e');
    }
  }

  Widget _corpo(List<Local> visiveis, Set<Perfil> perfis) {
    if (_carregando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erro != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_erro!, textAlign: TextAlign.center),
        ),
      );
    }
    if (!_buscou) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Busque um parque, restaurante, hotel ou outro lugar '
            'em Belo Horizonte e região.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (visiveis.isEmpty) {
      return const Center(child: Text('Nenhum local encontrado.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: visiveis.length,
      itemBuilder: (_, i) {
        final original = visiveis[i];
        return _LocalCard(
          local: original,
          consolidado: localConsolidado(
            original,
            _comunidade[original.id] ?? const [],
          ),
          perfis: perfis,
          aoVoltar: () => _carregarComunidade(_resultados),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Set<Perfil>>(
      valueListenable: PerfilService.selecionados,
      builder: (context, perfis, _) {
        final visiveis = _resultados
            .where((l) => _categoria == 'Todos' || l.categoria == _categoria)
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('É Acessível?'),
            actions: [
              IconButton(
                icon: const Icon(Icons.accessibility_new),
                tooltip: 'Meu perfil',
                onPressed: () => mostrarSeletorPerfil(context),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _buscar(),
                  decoration: InputDecoration(
                    labelText: 'Buscar lugar',
                    hintText: 'Ex.: parque, restaurante na Savassi',
                    border: const OutlineInputBorder(),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        BotaoVoz(controller: _controller, aoTerminar: _buscar),
                        IconButton(
                          icon: const Icon(Icons.search),
                          tooltip: 'Buscar',
                          onPressed: _buscar,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                child: Row(
                  children: [
                    const Icon(Icons.accessibility_new, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        perfis.isEmpty
                            ? 'Nenhum perfil escolhido'
                            : 'Perfil: ${perfis.map((p) => p.nome).join(', ')}',
                      ),
                    ),
                    TextButton(
                      onPressed: () => mostrarSeletorPerfil(context),
                      child: Text(perfis.isEmpty ? 'Escolher' : 'Alterar'),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height:
                    48 *
                    MediaQuery.textScalerOf(context)
                        .scale(1)
                        .clamp(1.0, 2.5)
                        .toDouble(),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: _categorias
                      .map(
                        (c) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(c),
                            selected: _categoria == c,
                            onSelected: (_) => setState(() => _categoria = c),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              Expanded(
                child: SafeArea(top: false, child: _corpo(visiveis, perfis)),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LocalCard extends StatelessWidget {
  /// Local com os dados do Google (é o que a tela de detalhe recebe).
  final Local local;

  /// O mesmo local já somando a comunidade (usado no resumo do cartão).
  final Local consolidado;
  final Set<Perfil> perfis;

  /// Chamado ao voltar da tela do local (a pessoa pode ter avaliado).
  final VoidCallback aoVoltar;

  const _LocalCard({
    required this.local,
    required this.consolidado,
    required this.perfis,
    required this.aoVoltar,
  });

  @override
  Widget build(BuildContext context) {
    final temInfo = consolidado.temInfoPara(perfis);
    final total = consolidado.relevantes(perfis).length;
    final confirmados = consolidado.confirmadosPara(perfis);
    final semInfo = consolidado.semInfoPara(perfis);

    final resumo = !temInfo
        ? (perfis.isEmpty
              ? 'Sem informação de acessibilidade'
              : 'Sem informação para o seu perfil')
        : '$confirmados de $total itens confirmados'
              '${perfis.isEmpty ? '' : ' para o seu perfil'}'
              ' · $semInfo sem informação';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(
          local.nome,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${local.categoria} · ${local.bairro}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    temInfo ? Icons.check_circle : Icons.help_outline,
                    size: 18,
                    color: temInfo ? Colors.green[700] : Colors.orange[800],
                  ),
                  const SizedBox(width: 6),
                  Expanded(child: Text(resumo)),
                ],
              ),
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => DetalheScreen(local: local)),
          );
          aoVoltar();
        },
      ),
    );
  }
}
