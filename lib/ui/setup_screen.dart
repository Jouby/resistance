import 'package:material_ui/material_ui.dart';

import '../game/engine.dart';
import '../game/rules.dart';
import '../services/storage.dart';
import 'game_screen.dart';
import 'theme.dart';
import 'widgets.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.storage});

  final Storage storage;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late final List<TextEditingController> _names;
  late int _count;
  late bool _narration;

  @override
  void initState() {
    super.initState();
    final saved = widget.storage.loadNames();
    _names = [
      for (var i = 0; i < maxPlayers; i++)
        TextEditingController(text: i < saved.length ? saved[i] : ''),
    ];
    _count = saved.length.clamp(minPlayers, maxPlayers);
    _narration = widget.storage.loadNarration();
  }

  @override
  void dispose() {
    for (final c in _names) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _start() async {
    final names = [for (final c in _names.take(_count)) c.text.trim()];
    await widget.storage.saveNames(names);
    await widget.storage.saveNarration(_narration);
    final game = GameState.create(names, narration: _narration);
    await widget.storage.saveGame(game);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(storage: widget.storage, initial: game),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final spies = infiltratorCount(_count);
    return Backdrop(
      title: 'NOUVELLE PARTIE',
      onHome: () => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Combien de joueurs ?', style: text.titleLarge),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var n = minPlayers; n <= maxPlayers; n++)
                ChoiceChip(
                  label: SizedBox(
                    width: 28,
                    child: Text('$n', textAlign: TextAlign.center),
                  ),
                  selected: n == _count,
                  onSelected: (_) => setState(() => _count = n),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const RoleBadge(role: Role.agent, size: 34),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_count - spies} agents',
                    style: const TextStyle(
                      color: Palette.agent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    '$spies infiltrés',
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      color: Palette.infiltrator,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const RoleBadge(role: Role.infiltrator, size: 34),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Prénoms', style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Dans l\'ordre où vous êtes assis : le rôle de meneur tourne dans cet ordre.',
            style: text.bodyMedium?.copyWith(color: Palette.muted),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _count; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TextField(
                controller: _names[i],
                textCapitalization: TextCapitalization.words,
                textInputAction: i < _count - 1
                    ? TextInputAction.next
                    : TextInputAction.done,
                maxLength: 16,
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'Joueur ${i + 1}',
                  prefixIcon: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(color: Palette.muted),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Panel(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _narration,
              onChanged: (on) => setState(() => _narration = on),
              title: const Text('Narration de la nuit'),
              subtitle: const Text(
                'Les infiltrés se reconnaissent les yeux ouverts pendant que le téléphone '
                'parle, au lieu de voir leurs complices à l\'écran.',
                style: TextStyle(color: Palette.muted),
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _start,
            icon: const Icon(Icons.shuffle_rounded),
            label: const Text('DISTRIBUER LES RÔLES'),
          ),
        ],
      ),
    );
  }
}
