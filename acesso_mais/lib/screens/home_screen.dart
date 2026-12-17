import 'package:flutter/material.dart';
import '../data/locais_exemplo.dart';
import '../models/local.dart';
import 'detalhe_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _busca = '';
  String _categoria = 'Todos';
  static const _categorias = ['Todos', 'Parque', 'Restaurante', 'Hotel'];

  @override
  Widget build(BuildContext context) {
    final termo = _busca.toLowerCase();
    final locais = locaisExemplo.where((l) {
      final okCategoria = _categoria == 'Todos' || l.categoria == _categoria;
      final okBusca = l.nome.toLowerCase().contains(termo) ||
          l.bairro.toLowerCase().contains(termo);
      return okCategoria && okBusca;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('É Acessível?')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar local ou bairro',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _busca = v),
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
              child: locais.isEmpty
                  ? const Center(child: Text('Nenhum local encontrado.'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: locais.length,
                      itemBuilder: (_, i) => _LocalCard(local: locais[i]),
                    ),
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
        ? '${local.confirmados} de ${local.recursos.length} recursos confirmados'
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
              Text('${local.categoria} · ${local.bairro}'),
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