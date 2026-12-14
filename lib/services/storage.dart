import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../game/engine.dart';

/// Saves the game in progress and the last table so a closed app loses nothing.
class Storage {
  Storage(this._prefs);

  static const _gameKey = 'game';
  static const _namesKey = 'names';
  static const _narrationKey = 'narration';

  final SharedPreferences _prefs;

  static Future<Storage> open() async =>
      Storage(await SharedPreferences.getInstance());

  GameState? loadGame() {
    final raw = _prefs.getString(_gameKey);
    if (raw == null) return null;
    try {
      return GameState.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } catch (_) {
      _prefs.remove(_gameKey);
      return null;
    }
  }

  Future<void> saveGame(GameState? game) => game == null
      ? _prefs.remove(_gameKey)
      : _prefs.setString(_gameKey, jsonEncode(game.toJson()));

  List<String> loadNames() => _prefs.getStringList(_namesKey) ?? const [];

  Future<void> saveNames(List<String> names) =>
      _prefs.setStringList(_namesKey, names);

  bool loadNarration() => _prefs.getBool(_narrationKey) ?? false;

  Future<void> saveNarration(bool on) => _prefs.setBool(_narrationKey, on);
}
