import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

/// The spoken "night", read aloud with the phone in the middle of the table.
const briefingLines = [
  'Tout le monde ferme les yeux et baisse la tête.',
  'Infiltrés, ouvrez les yeux et repérez vos complices.',
  'Cinq.',
  'Quatre.',
  'Trois.',
  'Deux.',
  'Un.',
  'Infiltrés, fermez les yeux.',
  'Tout le monde peut ouvrir les yeux. La première opération commence.',
];

class Narrator {
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;
  bool _cancelled = false;

  Future<void> _init() async {
    if (_ready) return;
    await _tts.setLanguage('fr-FR');
    await _tts.setPitch(1);
    await _tts.awaitSpeakCompletion(true);
    _ready = true;
  }

  /// Reads every line, calling [onLine] with the line being spoken.
  Future<void> play(void Function(int line) onLine) async {
    _cancelled = false;
    try {
      await _init();
      for (var i = 0; i < briefingLines.length && !_cancelled; i++) {
        onLine(i);
        final countdown = i >= 2 && i <= 6;
        await _tts.setSpeechRate(countdown ? 0.35 : 0.5);
        await _tts.speak(briefingLines[i]);
        if (countdown) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      }
    } catch (_) {
      // No voice on this device: the lines are still shown on screen.
      for (var i = 0; i < briefingLines.length && !_cancelled; i++) {
        onLine(i);
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    }
  }

  Future<void> stop() async {
    _cancelled = true;
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
