import 'package:flutter/material.dart';
import '../data/lugares_service.dart';
import '../models/local.dart';
import 'detalhe_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _servico = LugaresService();
  final _controller = TextEditingController();

  List<Local> _resultados = [];
  String _categoria = 'Todos';
  bool _carregando = false;
  bool _buscou = false;
  String? _erro;

  static const _categorias = ['Todos', 'Parque', 'Restaurante', 'Hotel', 'Outro'];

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
        _carregando = false;
      });
          } on LimiteAtingidoException {
      if (!mounted) return;
      setState(() {
        _erro = 'As buscas de novos lugares atingiram o limite de hoje. '
            'Tente de novo amanhã.';
        _carregando = false;
      });
    } catch (e) {
      debugPrint('Erro na busca: $e');
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível buscar agora. '
            'Verifique a internet e tente de novo.';
        _carregando = false;
      });
    }
  }

  Widget _corpo(List<Local> visiveis) {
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
      itemBuilder: (_, i) => _LocalCard(local: visiveis[i]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visiveis = _resultados
        .where((l) => _categoria == 'Todos' || l.categoria == _categoria)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Acesso+')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _buscar(),
              decoration: InputDecoration(
                hintText: 'Ex.: parque, restaurante na Savassi',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  tooltip: 'Buscar',
                  onPressed: _buscar,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: _categorias
                  .map((c) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c),
                          selected: _categoria == c,
                          onSelected: (_) => setState(() => _categoria = c),
                        ),
                      ))
                  .toList(),
            ),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: _corpo(visiveis),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocalCard extends StatelessWidget {
  final Local local;
  const _LocalCard({required this.local});

  @override
  Widget build(BuildContext context) {
    final temInfo = local.temInfo;
    final resumo = temInfo
        ? '${local.confirmados} confirmado(s) · '
            '${local.semInformacao} sem informação'
        : 'Sem informação de acessibilidade';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(local.nome,
            style: const TextStyle(fontWeight: FontWeight.bold)),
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
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DetalheScreen(local: local)),
        ),
      ),
    );
  }
}