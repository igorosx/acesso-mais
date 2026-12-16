import 'package:flutter/material.dart';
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
          child: ValueListenableBuilder<Set<Perfil>>(
            valueListenable: PerfilService.selecionados,
            builder: (context, selecionados, _) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Meu perfil',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  const Text(
                    'Escolha o que importa para você e o app mostra esses '
                    'itens primeiro. Você pode marcar mais de um. '
                    'Essa escolha fica só no seu celular.',
                  ),
                  const SizedBox(height: 8),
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
                        onPressed:
                            selecionados.isEmpty ? null : PerfilService.limpar,
                        child: const Text('Limpar'),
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
        ),
      ),
    );
  }
}