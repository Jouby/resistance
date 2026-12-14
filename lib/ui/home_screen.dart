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
    final saved = _saved;
    return Wall(
      tape: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('SECTEUR 7 · MUR EST', style: label(size: 11, spacing: 2)),
              Text('AN 0041', style: label(size: 11, spacing: 2)),
            ],
          ),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: PartyPoster(height: 320, tagged: true),
          ),
          const SizedBox(height: 26),
          Semantics(
            header: true,
            child: Text('INFILTRÉS', style: anton(64, spacing: 1, height: 1)),
          ),
          const SizedBox(height: 8),
          Text(
            'Le Réseau tente cinq opérations contre le Parti. '
            'Certains d\'entre vous le servent en secret.',
            style: body(size: 14, weight: FontWeight.w400),
          ),
          const Spacer(),
          const SizedBox(height: 24),
          if (saved != null) ...[
            PosterButton(
              label: 'REPRENDRE · OPÉRATION ${saved.mission + 1}',
              onPressed: () =>
                  _open(GameScreen(storage: widget.storage, initial: saved)),
            ),
            const SizedBox(height: 10),
          ],
          if (saved == null)
            PosterButton(
              label: 'REJOINDRE LE RÉSEAU',
              onPressed: () => _open(SetupScreen(storage: widget.storage)),
            )
          else
            StencilButton(
              label: 'NOUVELLE PARTIE',
              onPressed: () => _open(SetupScreen(storage: widget.storage)),
            ),
          const SizedBox(height: 10),
          StencilButton(
            label: 'CONSIGNES DU RÉSEAU',
            onPressed: () => _open(const RulesScreen()),
          ),
          const SizedBox(height: 12),
          Text(
            '5 À 10 JOUEURS — UN SEUL TÉLÉPHONE',
            style: label(size: 11, spacing: 1),
          ),
        ],
      ),
    );
  }
}
