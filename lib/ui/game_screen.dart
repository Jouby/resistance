import 'dart:math';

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
    final op = 'OPÉRATION ${game.mission + 1}';
    final roles = 'RÔLES';
    final (String title, Color? glow, Widget child) = switch (game.phase) {
      RevealPhase p => (
        '$roles — ${p.player + 1} / ${game.players.length}',
        p.visible
            ? (game.players[p.player].isInfiltrator
                  ? Palette.party
                  : Palette.network)
            : null,
        _Reveal(game, p, _dispatch),
      ),
      BriefingPhase() => (
        'LA NUIT',
        null,
        _Briefing(onDone: () => _dispatch(const FinishBriefing())),
      ),
      TeamPhase() => (op, null, _Team(game, _dispatch)),
      VotePhase() => (op, null, _Vote(game, _dispatch)),
      MissionPhase p => (op, null, _Mission(game, p, _dispatch)),
      ResultPhase p => (op, null, _Result(game, p, _dispatch)),
      OverPhase p => (
        'FIN DE PARTIE',
        p.winner == Role.agent ? Palette.network : Palette.party,
        _Over(game, p, onHome: _home),
      ),
    };
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _home();
      },
      child: Wall(
        title: title,
        glow: glow,
        onHome: _home,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [...previous, ?current],
          ),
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

String _names(GameState game, Iterable<int> players) =>
    players.map((i) => game.players[i].name).join(' · ');

// ---------------------------------------------------------------------------
// Role reveal: an official notice from the Ministry

class _Reveal extends StatelessWidget {
  const _Reveal(this.game, this.phase, this.dispatch);

  final GameState game;
  final RevealPhase phase;
  final Dispatch dispatch;

  @override
  Widget build(BuildContext context) {
    final player = game.players[phase.player];
    if (!phase.visible) {
      return HandOff(
        overline: 'PASSE LE TÉLÉPHONE À',
        name: player.name,
        hint: 'Vérifie que personne d\'autre ne regarde l\'écran.',
        button: 'JE SUIS ${player.name.toUpperCase()}',
        onPressed: () => dispatch(const ShowRole()),
      );
    }

    final spy = player.isInfiltrator;
    final mates = game.accomplicesOf(phase.player);
    // A stable, made-up notice number for the flavour.
    final notice =
        (1000 + (player.name.hashCode.abs() + phase.player * 97) % 9000)
            .toString()
            .padLeft(4, '0');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        TornPaper(
          angle: -1.5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'MINISTÈRE DE L\'ORDRE',
                        overflow: TextOverflow.fade,
                        softWrap: false,
                        style: anton(14, color: Palette.ink, spacing: 2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'AVIS Nº $notice',
                      style: anton(14, color: Palette.ink, spacing: 2),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CITOYEN', style: label(color: Palette.paperMuted)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        player.name.toUpperCase(),
                        style: anton(56, color: Palette.ink, height: 1.05),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                color: spy ? Palette.party : Palette.ink,
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                child: Row(
                  children: [
                    RoleIcon(
                      role: player.role,
                      size: 58,
                      color: spy ? Palette.ink : Palette.network,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'TU ES',
                            style: label(
                              color: spy ? Palette.ink : Palette.paper,
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              spy ? 'INFILTRÉ' : 'RÉSISTANT',
                              style: spy
                                  ? anton(
                                      52,
                                      color: Palette.paper,
                                      height: 1.05,
                                    )
                                  : stencil(38, height: 1.15),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          spy
              ? 'Tu sers le Parti. Fais-toi passer pour un résistant et sabote trois '
                    'opérations sans te faire repérer.'
              : 'Tu fais partie du Réseau. Fais réussir trois opérations et démasque '
                    'ceux qui servent le Parti. Tu ne peux jouer que Réussite.',
          style: body(color: Palette.paper),
        ),
        const SizedBox(height: 14),
        Panel(
          border: spy ? Palette.party : Palette.network,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              RoleIcon(role: player.role, size: 14),
              const SizedBox(width: 6),
              Text(
                spy ? 'TES COMPLICES' : 'TES ALLIÉS',
                style: label(
                  color: spy ? Palette.partyText : Palette.network,
                  size: 11,
                  spacing: 2,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  !spy
                      ? 'Inconnus. Méfie-toi.'
                      : game.narration
                      ? 'Révélés pendant la nuit.'
                      : _names(game, mates).toUpperCase(),
                  textAlign: TextAlign.end,
                  style: spy && !game.narration
                      ? anton(22, spacing: 1)
                      : body(size: 14, color: Palette.paper),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        const SizedBox(height: 20),
        Text(
          'Mémorise, puis arrache l\'affiche avant de passer le téléphone.',
          textAlign: TextAlign.center,
          style: body(size: 11, color: Palette.muted),
        ),
        const SizedBox(height: 10),
        AutoHideBar(onDone: () => dispatch(const HideRole())),
        PosterButton(
          label: 'CACHER ET PASSER',
          icon: Icons.visibility_off_outlined,
          iconColor: Palette.ink,
          onPressed: () => dispatch(const HideRole()),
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
    final line = _line;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text('COUVRE-FEU', style: anton(56, height: 1)),
        const SizedBox(height: 16),
        Text(
          'Tout le monde connaît son rôle. Monte le son, pose le téléphone au '
          'centre de la table et lance la narration.',
          style: body(),
        ),
        const Spacer(),
        if (line != null)
          TornPaper(
            angle: 1,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                briefingLines[line].toUpperCase(),
                style: anton(30, color: Palette.ink, height: 1.1),
              ),
            ),
          ),
        const Spacer(),
        StencilButton(
          label: _played ? 'REJOUER LA NARRATION' : 'LANCER LA NARRATION',
          onPressed: line != null && !_played ? null : _play,
        ),
        const SizedBox(height: 10),
        PosterButton(
          label: 'COMMENCER LA PARTIE',
          onPressed: () {
            _narrator.stop();
            widget.onDone();
          },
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
    final size = game.requiredTeamSize;
    final leader = game.players[game.leader].name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScoreTrack(game: game),
        const SizedBox(height: 10),
        RejectionMeter(
          count: game.rejections,
          showRule: game.players.length >= 7,
        ),
        const SizedBox(height: 22),
        Text('COMPOSER\nL\'ÉQUIPE', style: anton(56, height: 0.95)),
        const SizedBox(height: 10),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 4,
          children: [
            Text('Meneur :', style: body(size: 14)),
            Marked(leader),
            Text(
              'choisit $size membres'
              '${game.requiredSabotages > 1 ? ' (2 sabotages requis)' : ''}.',
              style: body(size: 14),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < game.players.length; i++)
              _MemberToggle(
                name: game.players[i].name,
                leader: i == game.leader,
                selected: game.team.contains(i),
                onTap: () => dispatch(ToggleMember(i)),
              ),
          ],
        ),
        const Spacer(),
        const SizedBox(height: 22),
        PosterButton(
          label: 'AU VOTE (${game.team.length}/$size)',
          onPressed: game.team.length == size
              ? () => dispatch(const SubmitTeam())
              : null,
        ),
        const SizedBox(height: 14),
        _History(game),
      ],
    );
  }
}

class _MemberToggle extends StatelessWidget {
  const _MemberToggle({
    required this.name,
    required this.leader,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final bool leader;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Palette.paper : Colors.transparent,
          border: Border.all(
            color: selected ? Palette.paper : Palette.line,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leader) ...[
              Icon(
                Icons.star,
                size: 16,
                color: selected ? Palette.ink : Palette.danger,
                semanticLabel: 'meneur',
              ),
              const SizedBox(width: 6),
            ],
            Text(
              name.toUpperCase(),
              style: anton(
                20,
                color: selected ? Palette.ink : Palette.paper,
                spacing: 1,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _History extends StatelessWidget {
  const _History(this.game);
  final GameState game;

  @override
  Widget build(BuildContext context) {
    if (game.proposals.isEmpty) return const SizedBox.shrink();
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text('RAPPORTS', style: label(color: Palette.paper)),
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
                      width: 40,
                      child: Text(
                        'OP.${m + 1}',
                        style: label(size: 11, spacing: 1),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${game.players[p.leader].name} → ${_names(game, p.team)}',
                        style: body(size: 13, color: Palette.paper),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _outcome(game, p),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _outcome(GameState game, Proposal p) {
    if (!p.accepted) {
      return Text('rejetée', style: body(size: 13, color: Palette.muted));
    }
    final result = game.results
        .where((r) => r.mission == p.mission)
        .firstOrNull;
    if (result == null) {
      return Text('en cours', style: body(size: 13, color: Palette.danger));
    }
    return Text(
      result.success
          ? 'réussie${result.sabotages > 0 ? ' (${result.sabotages}✕)' : ''}'
          : '${result.sabotages} sabotage${result.sabotages > 1 ? 's' : ''}',
      style: body(
        size: 13,
        color: result.success ? Palette.network : Palette.partyText,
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
    final lastChance = game.rejections == 4;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScoreTrack(game: game),
        const SizedBox(height: 10),
        RejectionMeter(
          count: game.rejections,
          showRule: game.players.length >= 7,
        ),
        const SizedBox(height: 22),
        Text('VOTE DE\nLA TABLE', style: anton(56, height: 0.95)),
        const SizedBox(height: 12),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            Text('Équipe proposée par', style: body(size: 14)),
            Marked(game.players[game.leader].name),
          ],
        ),
        const SizedBox(height: 14),
        TornPaper(
          angle: 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                for (var i = 0; i < game.team.length; i++)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      border: i < game.team.length - 1
                          ? const Border(
                              bottom: BorderSide(color: Palette.ink, width: 3),
                            )
                          : null,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            game.players[game.team[i]].name.toUpperCase(),
                            style: anton(28, color: Palette.ink),
                          ),
                        ),
                        Text(
                          (i + 1).toString().padLeft(2, '0'),
                          style: anton(15, color: Palette.ink),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'À trois, tout le monde vote : pouce levé ou baissé. '
          'Majorité stricte pour que l\'équipe parte.',
          style: body(size: 14),
        ),
        if (lastChance) ...[
          const SizedBox(height: 12),
          Panel(
            border: Palette.danger,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(
              'DERNIÈRE CHANCE : un 5ᵉ rejet donne la victoire aux infiltrés.',
              style: body(
                size: 13,
                color: Palette.danger,
                weight: FontWeight.w800,
              ),
            ),
          ),
        ],
        const Spacer(),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _VoteButton(
                title: 'POUR',
                subtitle: 'équipe acceptée',
                filled: true,
                onTap: () => dispatch(const Vote(accepted: true)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _VoteButton(
                title: 'CONTRE',
                subtitle: 'équipe rejetée (${game.rejections + 1}/5)',
                filled: false,
                onTap: () => dispatch(const Vote(accepted: false)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Neutral cream / black buttons, so votes never look like a camp.
class _VoteButton extends StatelessWidget {
  const _VoteButton({
    required this.title,
    required this.subtitle,
    required this.filled,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Palette.ink : Palette.paper;
    return Semantics(
      button: true,
      child: Material(
        color: filled ? Palette.paper : Palette.ink,
        shape: filled
            ? null
            : const Border.fromBorderSide(
                BorderSide(color: Palette.paper, width: 2),
              ),
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 76,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: anton(26, color: fg, height: 1)),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: body(size: 12, color: fg, weight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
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
    final player = game.players[game.team[phase.turn]];
    if (!phase.visible) {
      return HandOff(
        overline:
            'MEMBRE ${phase.turn + 1} / ${game.team.length} · PASSE LE TÉLÉPHONE À',
        name: player.name,
        hint: 'Choisis ta carte à l\'abri des regards.',
        button: 'JE SUIS ${player.name.toUpperCase()}',
        onPressed: () => dispatch(const ShowMissionCard()),
      );
    }

    final canSabotage = player.isInfiltrator;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text('CITOYEN', style: label()),
        Text(player.name.toUpperCase(), style: anton(56, height: 1.05)),
        const SizedBox(height: 6),
        Text('Choisis ta carte en secret.', style: body()),
        const Spacer(),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _MissionCardView(
                card: MissionCard.success,
                onTap: () => dispatch(const PlayCard(MissionCard.success)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MissionCardView(
                card: MissionCard.sabotage,
                dimmed: !canSabotage,
                onTap: canSabotage
                    ? () => dispatch(const PlayCard(MissionCard.sabotage))
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          canSabotage
              ? 'Une seule carte Sabotage peut suffire. Discrétion.'
              : 'Résistant : tu ne peux jouer que Réussite.',
          textAlign: TextAlign.center,
          style: body(size: 13, color: Palette.muted),
        ),
        const Spacer(),
      ],
    );
  }
}

/// Success: black with a khaki tick. Sabotage: solid red with a cross.
/// Face down: black with a yellow question mark.
class _MissionCardView extends StatelessWidget {
  const _MissionCardView({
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
    final (
      Color fill,
      Color fg,
      Color? border,
      IconData icon,
      String text,
      TextStyle style,
    ) = faceDown
        ? (
            Palette.ink,
            Palette.danger,
            Palette.danger,
            Icons.question_mark,
            'TOUCHER',
            stencil(16, color: Palette.danger),
          )
        : success
        ? (
            Palette.ink,
            Palette.network,
            Palette.network,
            Icons.check,
            'RÉUSSITE',
            stencil(18),
          )
        : (
            Palette.party,
            Palette.ink,
            null,
            Icons.close,
            'SABOTAGE',
            anton(22, color: Palette.ink, spacing: 1),
          );
    return Opacity(
      opacity: dimmed ? 0.2 : 1,
      child: Semantics(
        button: onTap != null,
        enabled: onTap != null,
        label: faceDown ? 'carte cachée' : text,
        child: Material(
          color: fill,
          shape: border == null
              ? null
              : Border.fromBorderSide(BorderSide(color: border, width: 2)),
          child: InkWell(
            onTap: onTap,
            child: AspectRatio(
              aspectRatio: 0.7,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: fg, size: 52),
                  const SizedBox(height: 10),
                  FittedBox(child: Text(text, style: style)),
                ],
              ),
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
    final result = game.results.last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text('POSEZ LE TÉLÉPHONE AU CENTRE', style: label()),
        const SizedBox(height: 6),
        Text('DÉPOUILLEMENT', style: anton(52, height: 1)),
        const SizedBox(height: 6),
        Text('Les cartes ont été mélangées.', style: body()),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < phase.cards.length; i++)
              SizedBox(
                width: 86,
                child: Transform.rotate(
                  angle: ((i % 3) - 1) * 2 * pi / 180,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: _MissionCardView(
                      key: ValueKey(i < phase.flipped),
                      card: phase.cards[i],
                      faceDown: i >= phase.flipped,
                      onTap: i == phase.flipped
                          ? () => dispatch(const FlipCard())
                          : null,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const Spacer(),
        const SizedBox(height: 24),
        if (!phase.allFlipped)
          PosterButton(
            label: 'RETOURNER UNE CARTE',
            icon: Icons.flip,
            iconColor: Palette.ink,
            onPressed: () => dispatch(const FlipCard()),
          )
        else ...[
          if (result.success)
            Panel(
              border: Palette.network,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('OPÉRATION RÉUSSIE', style: stencil(28, height: 1.1)),
                  const SizedBox(height: 4),
                  Text(_detail(result), style: body(color: Palette.paper)),
                ],
              ),
            )
          else
            Container(
              color: Palette.party,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'OPÉRATION SABOTÉE',
                    style: anton(32, color: Palette.ink, height: 1.05),
                  ),
                  const SizedBox(height: 4),
                  Text(_detail(result), style: body(color: Palette.ink)),
                ],
              ),
            ),
          const SizedBox(height: 14),
          PosterButton(
            label: 'CONTINUER',
            onPressed: () => dispatch(const Continue()),
          ),
        ],
      ],
    );
  }

  static String _detail(MissionResult r) => switch (r.sabotages) {
    0 => 'Aucun sabotage.',
    1 when r.success =>
      'Un sabotage, mais il en fallait deux. Quelqu\'un dans l\'équipe ment.',
    1 => 'Un sabotage.',
    final n => '$n sabotages.',
  };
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
    final network = phase.winner == Role.agent;
    List<String> names(Role role) => [
      for (final p in game.players)
        if (p.role == role) p.name.toUpperCase(),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PartyPoster(height: 220, compact: true, crossed: network),
        const SizedBox(height: 18),
        Text(
          network ? 'LE RÉSEAU\nL\'EMPORTE' : 'LES INFILTRÉS\nL\'EMPORTENT',
          style: network
              ? stencil(40, height: 1.05)
              : anton(44, color: Palette.partyText, height: 1),
        ),
        const SizedBox(height: 6),
        Text(switch ((phase.winner, phase.reason)) {
          (Role.agent, _) => 'Trois opérations réussies malgré les traîtres.',
          (_, EndReason.rejections) =>
            'Cinq équipes rejetées : le Réseau s\'est paralysé.',
          _ => 'Trois opérations sabotées. L\'ordre règne.',
        }, style: body(size: 14)),
        const SizedBox(height: 16),
        ScoreTrack(game: game, height: 36),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Panel(
                  border: Palette.network,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const RoleIcon(role: Role.agent, size: 14),
                          const SizedBox(width: 6),
                          Text(
                            'RÉSISTANTS',
                            style: label(
                              color: Palette.network,
                              size: 11,
                              spacing: 2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      for (final n in names(Role.agent))
                        Text(n, style: anton(20, height: 1.25)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  color: Palette.party,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const RoleIcon(
                            role: Role.infiltrator,
                            size: 14,
                            color: Palette.ink,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'INFILTRÉS',
                            style: label(
                              color: Palette.ink,
                              size: 11,
                              spacing: 2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      for (final n in names(Role.infiltrator))
                        Text(
                          n,
                          style: anton(20, color: Palette.ink, height: 1.25),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _History(game),
        const Spacer(),
        const SizedBox(height: 20),
        PosterButton(label: 'REPRENDRE LA LUTTE', onPressed: onHome),
      ],
    );
  }
}
