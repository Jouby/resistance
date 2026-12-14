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
    final spies = infiltratorCount(_count);
    return Wall(
      title: 'RECRUTEMENT',
      onHome: () => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Text('COMBIEN DE\nCITOYENS ?', style: anton(44, height: 1)),
          const SizedBox(height: 16),
          Row(
            children: [
              for (var n = minPlayers; n <= maxPlayers; n++) ...[
                if (n > minPlayers) const SizedBox(width: 6),
                Expanded(
                  child: _CountBox(
                    n: n,
                    selected: n == _count,
                    onTap: () => setState(() => _count = n),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Panel(
                  border: Palette.network,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      const RoleIcon(role: Role.agent, size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${_count - spies} RÉSISTANTS',
                            style: label(color: Palette.network, spacing: 1),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  color: Palette.party,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const RoleIcon(
                        role: Role.infiltrator,
                        size: 20,
                        color: Palette.ink,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$spies INFILTRÉS',
                            style: label(color: Palette.ink, spacing: 1),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Text('LES PRÉNOMS', style: anton(28, spacing: 1)),
          const SizedBox(height: 4),
          Text(
            'Dans l\'ordre où vous êtes assis : le rôle de meneur tourne dans cet ordre.',
            style: body(size: 13, color: Palette.muted),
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
                style: anton(22, spacing: 1),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'Joueur ${i + 1}',
                  hintStyle: anton(22, color: Palette.line, spacing: 1),
                  prefixIcon: SizedBox(
                    width: 48,
                    child: Center(
                      child: Text(
                        (i + 1).toString().padLeft(2, '0'),
                        style: label(color: Palette.muted, spacing: 1),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Panel(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NARRATION DE LA NUIT',
                        style: label(color: Palette.paper, spacing: 2),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Les infiltrés se reconnaissent les yeux ouverts pendant que '
                        'le téléphone parle, au lieu de voir leurs complices à l\'écran.',
                        style: body(size: 13, color: Palette.muted),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _narration,
                  onChanged: (on) => setState(() => _narration = on),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          PosterButton(label: 'DISTRIBUER LES RÔLES', onPressed: _start),
        ],
      ),
    );
  }
}

class _CountBox extends StatelessWidget {
  const _CountBox({
    required this.n,
    required this.selected,
    required this.onTap,
  });

  final int n;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '$n joueurs',
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 52,
        decoration: BoxDecoration(
          color: selected ? Palette.paper : Colors.transparent,
          border: Border.all(
            color: selected ? Palette.paper : Palette.line,
            width: 2,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          '$n',
          style: anton(24, color: selected ? Palette.ink : Palette.soft),
        ),
      ),
    ),
  );
}
