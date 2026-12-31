import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'ui.dart';

final _stt = SpeechToText();
String _lang = 'en_US'; // or 'ur_PK', remembered while the app is open

/// Mic button that types what the user says (English or Urdu) into [c].
class MicButton extends StatelessWidget {
  final TextEditingController c;
  const MicButton(this.c, {super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Speak',
    icon: const Icon(Icons.mic_none_rounded),
    onPressed: () async {
      if (!await _stt.initialize()) {
        if (context.mounted) toast(context, 'Voice typing is not available on this phone');
        return;
      }
      if (!context.mounted) return;
      final t = await showModalBottomSheet<String>(context: context, showDragHandle: true, builder: (_) => const _ListenSheet());
      if (t != null && t.trim().isNotEmpty) c.text = t.trim();
    },
  );
}

class _ListenSheet extends StatefulWidget {
  const _ListenSheet();
  @override
  State<_ListenSheet> createState() => _ListenSheetState();
}

class _ListenSheetState extends State<_ListenSheet> {
  String _words = '';
  bool _listening = false, _closed = false;

  @override
  void initState() {
    super.initState();
    _stt.statusListener = (s) {
      if (mounted) setState(() => _listening = s == SpeechToText.listeningStatus);
    };
    _start();
  }

  Future<void> _start() async {
    await _stt.cancel();
    setState(() => _words = '');
    await _stt.listen(
      onResult: (r) {
        if (!mounted) return;
        setState(() => _words = r.recognizedWords);
        if (r.finalResult && _words.isNotEmpty) _close(_words);
      },
      listenOptions: SpeechListenOptions(localeId: _lang, listenMode: ListenMode.search, cancelOnError: true),
    );
  }

  void _close(String? v) {
    if (_closed) return;
    _closed = true;
    Navigator.pop(context, v);
  }

  @override
  void dispose() {
    _stt.statusListener = null;
    _stt.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'en_US', label: Text('English')),
              ButtonSegment(value: 'ur_PK', label: Text('اردو')),
            ],
            selected: {_lang},
            onSelectionChanged: (s) {
              _lang = s.first;
              _start();
            },
          ),
          const SizedBox(height: 20),
          IconButton.filled(iconSize: 32, onPressed: _listening ? () => _close(_words) : _start, icon: Icon(_listening ? Icons.mic_rounded : Icons.mic_off_rounded)),
          const SizedBox(height: 12),
          Text(
            _words.isNotEmpty ? _words : (_listening ? 'Listening… say an item name' : 'Tap the mic to try again'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );
}
