import 'package:material_ui/material_ui.dart';

import '../models/perfil.dart';

void mostrarSeletorPerfil(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _SeletorPerfil(),
  );
}

class _SeletorPerfil extends StatelessWidget {
  const _SeletorPerfil();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tamanho do texto',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              ValueListenableBuilder<double>(
                valueListenable: ConfigTexto.fator,
                builder: (context, fator, _) {
                  return RadioGroup<double>(
                    groupValue: fator,
                    onChanged: (v) {
                      if (v != null) ConfigTexto.definir(v);
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: ConfigTexto.opcoes.entries
                          .map(
                            (e) => RadioListTile<double>(
                              value: e.key,
                              title: Text(e.value),
                            ),
                          )
                          .toList(),
                    ),
                  );
                },
              ),
              const Divider(height: 32),
              Text('Meu perfil', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text(
                'Escolha o que importa para você e o app mostra esses '
                'itens primeiro. Você pode marcar mais de um. '
                'Essa escolha fica só no seu celular.',
              ),
              const SizedBox(height: 8),
              ValueListenableBuilder<Set<Perfil>>(
                valueListenable: PerfilService.selecionados,
                builder: (context, selecionados, _) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ...Perfil.values.map(
                        (p) => CheckboxListTile(
                          value: selecionados.contains(p),
                          onChanged: (_) => PerfilService.alternar(p),
                          secondary: Icon(p.icone),
                          title: Text(p.nome),
                          subtitle: Text(p.descricao),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          TextButton(
                            onPressed: selecionados.isEmpty
                                ? null
                                : PerfilService.limpar,
                            child: const Text('Limpar perfil'),
                          ),
                          const Spacer(),
                          FilledButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Pronto'),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
