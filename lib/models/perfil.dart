import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum Perfil {
  mobilidade(
    'Mobilidade',
    'Cadeira de rodas, muletas ou mobilidade reduzida',
    Icons.accessible,
  ),
  visual('Visual', 'Cegueira ou baixa visão', Icons.visibility_off),
  auditiva('Auditiva', 'Surdez ou baixa audição', Icons.hearing_disabled),
  intelectual('Intelectual', 'Deficiência intelectual', Icons.psychology),
  autismo(
    'Autismo e sensorial',
    'Autismo ou sensibilidade a ruído e luz',
    Icons.spa,
  );

  final String nome;
  final String descricao;
  final IconData icone;
  const Perfil(this.nome, this.descricao, this.icone);
}

/// Guarda os perfis escolhidos, só neste celular.
class PerfilService {
  static const _chave = 'perfis_v1';

  static final ValueNotifier<Set<Perfil>> selecionados =
      ValueNotifier<Set<Perfil>>(<Perfil>{});

  static Future<void> carregar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final nomes = prefs.getStringList(_chave) ?? [];
      selecionados.value = <Perfil>{
        for (final n in nomes) ...Perfil.values.where((p) => p.name == n),
      };
    } catch (_) {
      // Se falhar, o app segue sem perfil escolhido.
    }
  }

  static Future<void> alternar(Perfil p) async {
    final novo = Set<Perfil>.of(selecionados.value);
    if (!novo.remove(p)) novo.add(p);
    selecionados.value = novo;
    await _salvar(novo);
  }

  static Future<void> limpar() async {
    selecionados.value = <Perfil>{};
    await _salvar(<Perfil>{});
  }

  static Future<void> _salvar(Set<Perfil> perfis) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_chave, perfis.map((e) => e.name).toList());
    } catch (_) {}
  }
}

/// Tamanho do texto escolhido dentro do app (soma-se ao tamanho do Android).
class ConfigTexto {
  static const _chave = 'texto_fator_v1';

  static final opcoes = <double, String>{
    1.0: 'Normal',
    1.3: 'Grande',
    1.7: 'Muito grande',
  };

  static final ValueNotifier<double> fator = ValueNotifier<double>(1.0);

  static Future<void> carregar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getDouble(_chave);
      if (v != null && opcoes.containsKey(v)) fator.value = v;
    } catch (_) {}
  }

  static Future<void> definir(double v) async {
    fator.value = v;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_chave, v);
    } catch (_) {}
  }
}
