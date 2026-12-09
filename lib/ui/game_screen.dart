import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../game/engine.dart';
import '../services/narrator.dart';
import '../services/storage.dart';
import 'theme.dart';
import 'widgets.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.storage, required this.initial});

  final Storage storage;
  final GameState initial;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GameState _game = _hideSecrets(widget.initial);

  /// A game reopened mid-reveal must not show someone's secret screen.
  static GameState _hideSecrets(GameState game) => switch (game.phase) {
    RevealPhase(:final player, visible: true) => game.copyWith(
      phase: RevealPhase(player),
    ),
    MissionPhase(:final turn, visible: true) => game.copyWith(
      phase: MissionPhase(turn),
    ),
    _ => game,
  };

  void _dispatch(GameAction action) {
    final next = _game.apply(action);
    if (identical(next, _game)) return;
    HapticFeedback.selectionClick();
    setState(() => _game = next);
    widget.storage.saveGame(next);
  }

  void _home() => Navigator.of(context).popUntil((route) => route.isFirst);

  @override
  Widget build(BuildContext context) {
    final game = _game;
    final (title, child) = switch (game.phase) {
      RevealPhase p => ('DISTRIBUTION DES RÔLES', _Reveal(game, p, _dispatch)),
      BriefingPhase() => (
        'LA NUIT',
        _Briefing(onDone: () => _dispatch(const FinishBriefing())),
      ),
      TeamPhase() => ('OPÉRATION ${game.mission + 1}', _Team(game, _dispatch)),
      VotePhase() => ('OPÉRATION ${game.mission + 1}', _Vote(game, _dispatch)),
      MissionPhase p => (
        'OPÉRATION ${game.mission + 1}',
        _Mission(game, p, _dispatch),
      ),
      ResultPhase p => (
        'OPÉRATION ${game.mission + 1}',
        _Result(game, p, _dispatch),
      ),
      OverPhase p => ('FIN DE PARTIE', _Over(game, p, onHome: _home)),
    };
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _home();
      },
      child: Backdrop(
        title: title,
        onHome: _home,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: KeyedSubtree(
            key: ValueKey(game.phase.toJson().toString()),
            child: child,
          ),
        ),
      ),
    );
  }
}

typedef Dispatch = void Function(GameAction action);

TextTheme _text(BuildContext context) => Theme.of(context).textTheme;

String _names(GameState game, Iterable<int> players) =>
    players.map((i) => game.players[i].name).join(', ');

// ---------------------------------------------------------------------------
// Role reveal

class _Reveal extends StatelessWidget {
  const _Reveal(this.game, this.phase, this.dispatch);

  final GameState game;
  final RevealPhase phase;
  final Dispatch dispatch;

  @override
  Widget build(BuildContext context) {
    final player = game.players[phase.player];
    final progress = '${phase.player + 1} / ${game.players.length}';
    if (!phase.visible) {
      return HandOff(
        overline: 'Passe le téléphone à',
        name: player.name,
        hint: 'Joueur $progress. Vérifie que personne ne regarde l\'écran.',
        button: 'JE SUIS ${player.name.toUpperCase()}',
        onPressed: () => dispatch(const ShowRole()),
      );
    }

    final text = _text(context);
    final color = Palette.of(player.role);
    final agent = player.role == Role.agent;
    final mates = game.accomplicesOf(phase.player);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text(
          player.name,
          textAlign: TextAlign.center,
          style: text.titleMedium?.copyWith(color: Palette.muted),
        ),
        const SizedBox(height: 16),
        Center(child: RoleBadge(role: player.role, size: 160)),
        const SizedBox(height: 20),
        Text(
          agent ? 'AGENT DU RÉSEAU' : 'INFILTRÉ',
          textAlign: TextAlign.center,
          style: text.headlineMedium?.copyWith(color: color, letterSpacing: 2),
        ),
        const SizedBox(height: 12),
        Text(
          agent
              ? 'Fais réussir trois opérations et démasque les infiltrés. '
                    'Tu ne peux jouer que des cartes Réussite.'
              : 'Fais-toi passer pour un agent et sabote trois opérations sans te faire repérer.',
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(height: 1.5),
        ),
        if (!agent) ...[
          const SizedBox(height: 16),
          Panel(
            color: Palette.infiltrator,
            child: Text(
              game.narration
                  ? 'Tes complices se révéleront pendant la nuit, quand le téléphone parlera.'
                  : 'Tes complices : ${_names(game, mates)}',
              textAlign: TextAlign.center,
              style: text.titleMedium,
            ),
          ),
        ],
        const SizedBox(height: 28),
        AutoHideBar(seconds: 10, onDone: () => dispatch(const HideRole())),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => dispatch(const HideRole()),
          icon: const Icon(Icons.visibility_off_outlined),
          label: const Text('CACHER ET PASSER'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Spoken night

class _Briefing extends StatefulWidget {
  const _Briefing({required this.onDone});
  final VoidCallback onDone;

  @override
  State<_Briefing> createState() => _BriefingState();
}

class _BriefingState extends State<_Briefing> {
  final _narrator = Narrator();
  int? _line;
  bool _played = false;

  @override
  void dispose() {
    _narrator.stop();
    super.dispose();
  }

  Future<void> _play() async {
    setState(() => _line = 0);
    await _narrator.play((i) {
      if (mounted) setState(() => _line = i);
    });
    if (mounted) setState(() => _played = true);
  }

  @override
  Widget build(BuildContext context) {
    final text = _text(context);
    final line = _line;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.nightlight_round, size: 56, color: Palette.signal),
        const SizedBox(height: 20),
        Text(
          line == null
              ? 'Tout le monde connaît son rôle. Monte le son, pose le téléphone au '
                    'centre de la table et lance la narration.'
              : briefingLines[line],
          textAlign: TextAlign.center,
          style: (line == null ? text.titleMedium : text.headlineSmall)
              ?.copyWith(height: 1.4),
        ),
        const SizedBox(height: 40),
        OutlinedButton.icon(
          onPressed: line != null && !_played ? null : _play,
          icon: Icon(
            _played ? Icons.replay_rounded : Icons.record_voice_over_outlined,
          ),
          label: Text(_played ? 'REJOUER' : 'LANCER LA NARRATION'),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () {
            _narrator.stop();
            widget.onDone();
          },
          child: const Text('COMMENCER LA PARTIE'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Team building

class _Team extends StatelessWidget {
  const _Team(this.game, this.dispatch);

  final GameState game;
  final Dispatch dispatch;

  @override
  Widget build(BuildContext context) {
    final text = _text(context);
    final size = game.requiredTeamSize;
    final leader = game.players[game.leader].name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScoreTrack(game: game),
        const SizedBox(height: 4),
        RejectionMeter(count: game.rejections),
        const SizedBox(height: 20),
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'Meneur : '),
              TextSpan(
                text: leader,
                style: const TextStyle(color: Palette.signal),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: text.headlineSmall,
        ),
        const SizedBox(height: 6),
        Text(
          '$leader choisit $size membres pour l\'opération'
          '${game.requiredSabotages > 1 ? ' (il faudra 2 sabotages pour la faire échouer)' : ''}.',
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(color: Palette.muted),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < game.players.length; i++)
              FilterChip(
                avatar: i == game.leader
                    ? const Icon(
                        Icons.star_rounded,
                        size: 18,
                        color: Palette.signal,
                      )
                    : null,
                label: Text(game.players[i].name),
                selected: game.team.contains(i),
                showCheckmark: i != game.leader,
                onSelected: (_) => dispatch(ToggleMember(i)),
              ),
          ],
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: game.team.length == size
              ? () => dispatch(const SubmitTeam())
              : null,
          child: Text('SOUMETTRE AU VOTE (${game.team.length}/$size)'),
        ),
        const SizedBox(height: 20),
        _History(game),
      ],
    );
  }
}

class _History extends StatelessWidget {
  const _History(this.game);
  final GameState game;

  @override
  Widget build(BuildContext context) {
    if (game.proposals.isEmpty) return const SizedBox.shrink();
    final text = _text(context);
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Historique'),
          childrenPadding: const EdgeInsets.only(bottom: 12),
          children: [
            for (var m = 0; m <= game.mission; m++)
              for (final p in game.proposals.where((p) => p.mission == m))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 36,
                        child: Text(
                          'Op.${m + 1}',
                          style: text.bodySmall?.copyWith(color: Palette.muted),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${game.players[p.leader].name} → ${_names(game, p.team)}',
                          style: text.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _outcome(game, p),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _outcome(GameState game, Proposal p) {
    if (!p.accepted) {
      return const Text('rejetée', style: TextStyle(color: Palette.muted));
    }
    final result = game.results
        .where((r) => r.mission == p.mission)
        .firstOrNull;
    if (result == null) {
      return const Text('en cours', style: TextStyle(color: Palette.signal));
    }
    return Text(
      result.success
          ? 'réussie${result.sabotages > 0 ? ' (${result.sabotages}✕)' : ''}'
          : '${result.sabotages} sabotage${result.sabotages > 1 ? 's' : ''}',
      style: TextStyle(
        color: result.success ? Palette.agent : Palette.infiltrator,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Table vote

class _Vote extends StatelessWidget {
  const _Vote(this.game, this.dispatch);

  final GameState game;
  final Dispatch dispatch;

  @override
  Widget build(BuildContext context) {
    final text = _text(context);
    final lastChance = game.rejections == 4;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.how_to_vote_outlined, size: 56, color: Palette.signal),
        const SizedBox(height: 16),
        Text(
          'Vote de la table',
          textAlign: TextAlign.center,
          style: text.headlineMedium,
        ),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            children: [
              Text(
                'Équipe proposée par ${game.players[game.leader].name}',
                style: text.bodyMedium?.copyWith(color: Palette.muted),
              ),
              const SizedBox(height: 8),
              Text(
                _names(game, game.team),
                textAlign: TextAlign.center,
                style: text.titleLarge,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'À trois, tout le monde vote en même temps : pouce levé ou baissé. '
          'Il faut une majorité stricte pour que l\'équipe parte.',
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(color: Palette.muted, height: 1.5),
        ),
        if (lastChance) ...[
          const SizedBox(height: 16),
          Panel(
            color: Palette.infiltrator,
            child: Text(
              'Dernière chance : un 5ᵉ rejet donne la victoire aux infiltrés.',
              textAlign: TextAlign.center,
              style: text.titleMedium?.copyWith(color: Palette.infiltrator),
            ),
          ),
        ],
        const SizedBox(height: 28),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: Palette.agent),
          onPressed: () => dispatch(const Vote(accepted: true)),
          icon: const Icon(Icons.thumb_up_alt_outlined),
          label: const Text('ÉQUIPE ACCEPTÉE'),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Palette.infiltrator,
            foregroundColor: Palette.text,
          ),
          onPressed: () => dispatch(const Vote(accepted: false)),
          icon: const Icon(Icons.thumb_down_alt_outlined),
          label: Text('ÉQUIPE REJETÉE (${game.rejections + 1}/5)'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Secret mission cards

class _Mission extends StatelessWidget {
  const _Mission(this.game, this.phase, this.dispatch);

  final GameState game;
  final MissionPhase phase;
  final Dispatch dispatch;

  @override
  Widget build(BuildContext context) {
    final index = game.team[phase.turn];
    final player = game.players[index];
    if (!phase.visible) {
      return HandOff(
        overline:
            'Membre ${phase.turn + 1} / ${game.team.length} · passe le téléphone à',
        name: player.name,
        hint: 'Choisis ta carte à l\'abri des regards.',
        button: 'JE SUIS ${player.name.toUpperCase()}',
        onPressed: () => dispatch(const ShowMissionCard()),
      );
    }

    final text = _text(context);
    final canSabotage = player.isInfiltrator;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          player.name,
          textAlign: TextAlign.center,
          style: text.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'Choisis ta carte',
          textAlign: TextAlign.center,
          style: text.titleMedium?.copyWith(color: Palette.muted),
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(
              child: _CardButton(
                card: MissionCard.success,
                onTap: () => dispatch(const PlayCard(MissionCard.success)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _CardButton(
                card: MissionCard.sabotage,
                onTap: canSabotage
                    ? () => dispatch(const PlayCard(MissionCard.sabotage))
                    : null,
                dimmed: !canSabotage,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          canSabotage
              ? 'Une seule carte Sabotage peut suffire. Discrétion.'
              : 'Agent du Réseau : tu ne peux jouer que Réussite.',
          textAlign: TextAlign.center,
          style: text.bodyMedium?.copyWith(color: Palette.muted),
        ),
      ],
    );
  }
}

class _CardButton extends StatelessWidget {
  const _CardButton({
    super.key,
    required this.card,
    required this.onTap,
    this.faceDown = false,
    this.dimmed = false,
  });

  final MissionCard card;
  final VoidCallback? onTap;
  final bool faceDown;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final success = card == MissionCard.success;
    final color = faceDown
        ? Palette.signal
        : success
        ? Palette.agent
        : Palette.infiltrator;
    return Opacity(
      opacity: dimmed ? 0.25 : 1,
      child: Material(
        color: color.withValues(alpha: faceDown ? 0.08 : 0.14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: color, width: 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: AspectRatio(
            aspectRatio: 0.7,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  faceDown
                      ? Icons.question_mark_rounded
                      : success
                      ? Icons.verified_outlined
                      : Icons.local_fire_department_outlined,
                  color: color,
                  size: 52,
                ),
                const SizedBox(height: 12),
                Text(
                  faceDown
                      ? 'TOUCHER'
                      : success
                      ? 'RÉUSSITE'
                      : 'SABOTAGE',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Mission result

class _Result extends StatelessWidget {
  const _Result(this.game, this.phase, this.dispatch);

  final GameState game;
  final ResultPhase phase;
  final Dispatch dispatch;

  @override
  Widget build(BuildContext context) {
    final text = _text(context);
    final result = game.results.last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Posez le téléphone au centre',
          textAlign: TextAlign.center,
          style: text.titleMedium?.copyWith(color: Palette.muted),
        ),
        const SizedBox(height: 4),
        Text(
          'Les cartes ont été mélangées',
          textAlign: TextAlign.center,
          style: text.headlineSmall,
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            for (var i = 0; i < phase.cards.length; i++)
              SizedBox(
                width: 92,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: _CardButton(
                    key: ValueKey(i < phase.flipped),
                    card: phase.cards[i],
                    faceDown: i >= phase.flipped,
                    onTap: i == phase.flipped
                        ? () => dispatch(const FlipCard())
                        : null,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 28),
        if (!phase.allFlipped)
          FilledButton(
            onPressed: () => dispatch(const FlipCard()),
            child: const Text('RETOURNER UNE CARTE'),
          )
        else ...[
          Panel(
            color: result.success ? Palette.agent : Palette.infiltrator,
            child: Column(
              children: [
                Text(
                  result.success ? 'OPÉRATION RÉUSSIE' : 'OPÉRATION SABOTÉE',
                  style: text.headlineSmall?.copyWith(
                    color: result.success ? Palette.agent : Palette.infiltrator,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  switch (result.sabotages) {
                    0 => 'Aucun sabotage.',
                    1 when result.success => 'Un sabotage, mais il en fallait deux. Quelqu\'un dans l\'équipe ment.',
                    1 => 'Un sabotage.',
                    final n => '$n sabotages.',
                  },
                  textAlign: TextAlign.center,
                  style: text.bodyLarge,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => dispatch(const Continue()),
            child: const Text('CONTINUER'),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Game over

class _Over extends StatelessWidget {
  const _Over(this.game, this.phase, {required this.onHome});

  final GameState game;
  final OverPhase phase;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final text = _text(context);
    final color = Palette.of(phase.winner);
    final agents = phase.winner == Role.agent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: RoleBadge(role: phase.winner, size: 120)),
        const SizedBox(height: 16),
        Text(
          agents ? 'LE RÉSEAU L\'EMPORTE' : 'LES INFILTRÉS L\'EMPORTENT',
          textAlign: TextAlign.center,
          style: text.headlineMedium?.copyWith(
            color: color,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          switch ((phase.winner, phase.reason)) {
            (Role.agent, _) => 'Trois opérations réussies malgré les traîtres.',
            (_, EndReason.rejections) =>
              'Cinq équipes rejetées : le Réseau s\'est paralysé.',
            _ => 'Trois opérations sabotées.',
          },
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(color: Palette.muted),
        ),
        const SizedBox(height: 20),
        ScoreTrack(game: game),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Les rôles', style: text.titleMedium),
              const SizedBox(height: 8),
              for (final p in game.players)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      RoleBadge(role: p.role, size: 26),
                      const SizedBox(width: 10),
                      Expanded(child: Text(p.name, style: text.bodyLarge)),
                      Text(
                        p.isInfiltrator ? 'Infiltré' : 'Agent',
                        style: TextStyle(
                          color: Palette.of(p.role),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _History(game),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: onHome,
          child: const Text('RETOUR À L\'ACCUEIL'),
        ),
      ],
    );
  }
}
