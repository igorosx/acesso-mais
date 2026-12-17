import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:acesso_mais/models/perfil.dart';
import 'package:acesso_mais/widgets/seletor_perfil.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ConfigTexto.fator.value = 1.0;
    PerfilService.selecionados.value = {};
  });

  Future<void> abrirSeletor(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => mostrarSeletorPerfil(context),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('escolher "Grande" muda e salva o tamanho do texto', (
    tester,
  ) async {
    await abrirSeletor(tester);

    await tester.tap(find.text('Grande'));
    await tester.pumpAndSettle();

    expect(ConfigTexto.fator.value, 1.3);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('texto_fator_v1'), 1.3);
  });

  testWidgets('marcar um perfil guarda a escolha', (tester) async {
    await abrirSeletor(tester);

    await tester.tap(find.text('Visual'));
    await tester.pumpAndSettle();

    expect(PerfilService.selecionados.value, {Perfil.visual});
  });
}
