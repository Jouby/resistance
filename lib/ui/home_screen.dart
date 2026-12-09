import 'package:material_ui/material_ui.dart';

import '../game/engine.dart';
import '../services/storage.dart';
import 'game_screen.dart';
import 'rules_screen.dart';
import 'setup_screen.dart';
import 'theme.dart';
import 'widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.storage});

  final Storage storage;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GameState? _saved;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    final game = widget.storage.loadGame();
    setState(() => _saved = game?.phase is OverPhase ? null : game);
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final saved = _saved;
    return Backdrop(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          const Center(child: Emblem(size: 150)),
          const SizedBox(height: 28),
          Text(
            'INFILTRÉS',
            textAlign: TextAlign.center,
            style: text.displaySmall,
          ),
          const SizedBox(height: 10),
          Text(
            'Le Réseau prépare cinq opérations.\nCertains d\'entre vous travaillent pour l\'ennemi.',
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(color: Palette.muted, height: 1.5),
          ),
          const SizedBox(height: 48),
          if (saved != null) ...[
            FilledButton.icon(
              onPressed: () =>
                  _open(GameScreen(storage: widget.storage, initial: saved)),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text('REPRENDRE · OPÉRATION ${saved.mission + 1}'),
            ),
            const SizedBox(height: 12),
          ],
          (saved == null ? FilledButton.icon : OutlinedButton.icon)(
            onPressed: () => _open(SetupScreen(storage: widget.storage)),
            icon: const Icon(Icons.group_add_outlined),
            label: const Text('NOUVELLE PARTIE'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _open(const RulesScreen()),
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('RÈGLES'),
          ),
          const SizedBox(height: 24),
          Text(
            '5 à 10 joueurs · un seul téléphone',
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: Palette.muted),
          ),
        ],
      ),
    );
  }
}
