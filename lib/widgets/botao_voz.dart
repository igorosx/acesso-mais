import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Botão de microfone: a pessoa fala e o texto aparece no campo.
class BotaoVoz extends StatefulWidget {
  final TextEditingController controller;

  /// Chamado quando o ditado termina (ex.: fazer a busca).
  final VoidCallback? aoTerminar;

  /// true: acrescenta ao texto que já existe (bom para comentários).
  final bool acrescentar;

  const BotaoVoz({
    super.key,
    required this.controller,
    this.aoTerminar,
    this.acrescentar = false,
  });

  @override
  State<BotaoVoz> createState() => _BotaoVozState();
}

class _BotaoVozState extends State<BotaoVoz> {
  final _stt = SpeechToText();
  bool _pronto = false;
  bool _ouvindo = false;
  String _base = '';

  @override
  void dispose() {
    _stt.cancel();
    super.dispose();
  }

  void _aviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  void _terminou() {
    if (!mounted || !_ouvindo) return;
    setState(() => _ouvindo = false);
    widget.aoTerminar?.call();
  }

  Future<void> _alternar() async {
    if (_ouvindo) {
      await _stt.stop();
      _terminou();
      return;
    }

    if (!_pronto) {
      _pronto = await _stt.initialize(
        onError: (e) {
          debugPrint('Erro no ditado: ${e.errorMsg}');
          if (mounted && _ouvindo) setState(() => _ouvindo = false);
        },
        onStatus: (s) {
          if (s == 'done' || s == 'notListening') _terminou();
        },
      );
    }

    if (!_pronto) {
      _aviso(
        'Não foi possível usar o microfone. '
        'Confira a permissão do app nas configurações do celular.',
      );
      return;
    }

    final atual = widget.controller.text.trim();
    _base = (widget.acrescentar && atual.isNotEmpty) ? '$atual ' : '';

    setState(() => _ouvindo = true);

    await _stt.listen(
      listenOptions: SpeechListenOptions(
        localeId: 'pt_BR',
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
      ),
      onResult: (r) {
        widget.controller.text = _base + r.recognizedWords;
        widget.controller.selection = TextSelection.collapsed(
          offset: widget.controller.text.length,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(_ouvindo ? Icons.mic : Icons.mic_none),
      color: _ouvindo ? Colors.red.shade700 : null,
      tooltip: _ouvindo ? 'Parar de ouvir' : 'Falar em vez de digitar',
      onPressed: _alternar,
    );
  }
}
