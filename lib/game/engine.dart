/// Pure game logic: state, actions and the reducer that applies them.
library;

import 'dart:math';

import 'rules.dart';

enum Role { agent, infiltrator }

enum MissionCard { success, sabotage }

enum EndReason { missions, rejections }

class Player {
  const Player(this.name, this.role);

  final String name;
  final Role role;

  bool get isInfiltrator => role == Role.infiltrator;

  Map<String, Object?> toJson() => {'name': name, 'role': role.name};

  factory Player.fromJson(Map<String, Object?> json) => Player(
    json['name'] as String,
    Role.values.byName(json['role'] as String),
  );
}

/// A team put to the table vote.
class Proposal {
  const Proposal({
    required this.mission,
    required this.leader,
    required this.team,
    required this.accepted,
  });

  final int mission;
  final int leader;
  final List<int> team;
  final bool accepted;

  Map<String, Object?> toJson() => {
    'mission': mission,
    'leader': leader,
    'team': team,
    'accepted': accepted,
  };

  factory Proposal.fromJson(Map<String, Object?> json) => Proposal(
    mission: json['mission'] as int,
    leader: json['leader'] as int,
    team: (json['team'] as List).cast<int>(),
    accepted: json['accepted'] as bool,
  );
}

class MissionResult {
  const MissionResult({
    required this.mission,
    required this.leader,
    required this.team,
    required this.sabotages,
    required this.success,
  });

  final int mission;
  final int leader;
  final List<int> team;
  final int sabotages;
  final bool success;

  Map<String, Object?> toJson() => {
    'mission': mission,
    'leader': leader,
    'team': team,
    'sabotages': sabotages,
    'success': success,
  };

  factory MissionResult.fromJson(Map<String, Object?> json) => MissionResult(
    mission: json['mission'] as int,
    leader: json['leader'] as int,
    team: (json['team'] as List).cast<int>(),
    sabotages: json['sabotages'] as int,
    success: json['success'] as bool,
  );
}

sealed class Phase {
  const Phase();

  Map<String, Object?> toJson();

  static Phase fromJson(Map<String, Object?> json) => switch (json['kind']) {
    'reveal' => RevealPhase(
      json['player'] as int,
      visible: json['visible'] as bool,
    ),
    'briefing' => const BriefingPhase(),
    'team' => const TeamPhase(),
    'vote' => const VotePhase(),
    'mission' => MissionPhase(
      json['turn'] as int,
      visible: json['visible'] as bool,
    ),
    'result' => ResultPhase(
      (json['cards'] as List)
          .map((c) => MissionCard.values.byName(c as String))
          .toList(),
      flipped: json['flipped'] as int,
    ),
    'over' => OverPhase(
      Role.values.byName(json['winner'] as String),
      EndReason.values.byName(json['reason'] as String),
    ),
    _ => throw FormatException('Phase inconnue: ${json['kind']}'),
  };
}

/// Players look at their secret role one after the other.
class RevealPhase extends Phase {
  const RevealPhase(this.player, {this.visible = false});
  final int player;
  final bool visible;
  @override
  Map<String, Object?> toJson() => {
    'kind': 'reveal',
    'player': player,
    'visible': visible,
  };
}

/// Optional spoken "night" where infiltrators recognise each other.
class BriefingPhase extends Phase {
  const BriefingPhase();
  @override
  Map<String, Object?> toJson() => {'kind': 'briefing'};
}

/// The leader picks a team.
class TeamPhase extends Phase {
  const TeamPhase();
  @override
  Map<String, Object?> toJson() => {'kind': 'team'};
}

/// The whole table votes on the proposed team.
class VotePhase extends Phase {
  const VotePhase();
  @override
  Map<String, Object?> toJson() => {'kind': 'vote'};
}

/// Team members secretly play a card one after the other.
class MissionPhase extends Phase {
  const MissionPhase(this.turn, {this.visible = false});
  final int turn;
  final bool visible;
  @override
  Map<String, Object?> toJson() => {
    'kind': 'mission',
    'turn': turn,
    'visible': visible,
  };
}

/// Shuffled cards are turned over one by one.
class ResultPhase extends Phase {
  const ResultPhase(this.cards, {this.flipped = 0});
  final List<MissionCard> cards;
  final int flipped;
  bool get allFlipped => flipped >= cards.length;
  @override
  Map<String, Object?> toJson() => {
    'kind': 'result',
    'cards': cards.map((c) => c.name).toList(),
    'flipped': flipped,
  };
}

class OverPhase extends Phase {
  const OverPhase(this.winner, this.reason);
  final Role winner;
  final EndReason reason;
  @override
  Map<String, Object?> toJson() => {
    'kind': 'over',
    'winner': winner.name,
    'reason': reason.name,
  };
}

sealed class GameAction {
  const GameAction();
}

class ShowRole extends GameAction {
  const ShowRole();
}

class HideRole extends GameAction {
  const HideRole();
}

class FinishBriefing extends GameAction {
  const FinishBriefing();
}

class ToggleMember extends GameAction {
  const ToggleMember(this.player);
  final int player;
}

class SubmitTeam extends GameAction {
  const SubmitTeam();
}

class Vote extends GameAction {
  const Vote({required this.accepted});
  final bool accepted;
}

class ShowMissionCard extends GameAction {
  const ShowMissionCard();
}

class PlayCard extends GameAction {
  const PlayCard(this.card);
  final MissionCard card;
}

class FlipCard extends GameAction {
  const FlipCard();
}

class Continue extends GameAction {
  const Continue();
}

class GameState {
  const GameState({
    required this.players,
    required this.narration,
    required this.leader,
    required this.mission,
    required this.rejections,
    required this.team,
    required this.cards,
    required this.proposals,
    required this.results,
    required this.phase,
  });

  /// Deals roles at random. Blank names become "Joueur n".
  factory GameState.create(
    List<String> names, {
    bool narration = false,
    Random? random,
  }) {
    checkPlayerCount(names.length);
    final rng = random ?? Random();
    final spies = infiltratorCount(names.length);
    final roles = [
      for (var i = 0; i < names.length; i++)
        i < spies ? Role.infiltrator : Role.agent,
    ]..shuffle(rng);
    return GameState(
      players: [
        for (var i = 0; i < names.length; i++)
          Player(
            names[i].trim().isEmpty ? 'Joueur ${i + 1}' : names[i].trim(),
            roles[i],
          ),
      ],
      narration: narration,
      leader: rng.nextInt(names.length),
      mission: 0,
      rejections: 0,
      team: const [],
      cards: const [],
      proposals: const [],
      results: const [],
      phase: const RevealPhase(0),
    );
  }

  final List<Player> players;
  final bool narration;
  final int leader;
  final int mission;
  final int rejections;
  final List<int> team;
  final List<MissionCard> cards;
  final List<Proposal> proposals;
  final List<MissionResult> results;
  final Phase phase;

  int get requiredTeamSize => teamSize(players.length, mission);
  int get requiredSabotages => sabotagesNeeded(players.length, mission);
  int get agentWins => results.where((r) => r.success).length;
  int get infiltratorWins => results.length - agentWins;

  /// Other infiltrators a given infiltrator should know about.
  List<int> accomplicesOf(int player) => [
    if (players[player].isInfiltrator)
      for (var i = 0; i < players.length; i++)
        if (i != player && players[i].isInfiltrator) i,
  ];

  /// Rejected proposals for the current operation, in order.
  List<Proposal> get currentProposals =>
      proposals.where((p) => p.mission == mission).toList();

  GameState copyWith({
    int? leader,
    int? mission,
    int? rejections,
    List<int>? team,
    List<MissionCard>? cards,
    List<Proposal>? proposals,
    List<MissionResult>? results,
    Phase? phase,
  }) => GameState(
    players: players,
    narration: narration,
    leader: leader ?? this.leader,
    mission: mission ?? this.mission,
    rejections: rejections ?? this.rejections,
    team: team ?? this.team,
    cards: cards ?? this.cards,
    proposals: proposals ?? this.proposals,
    results: results ?? this.results,
    phase: phase ?? this.phase,
  );

  int get _nextLeader => (leader + 1) % players.length;

  /// Applies an action. Actions that are not allowed right now return the same state.
  GameState apply(GameAction action, {Random? random}) {
    final p = phase;
    switch (action) {
      case ShowRole():
        if (p is! RevealPhase || p.visible) return this;
        return copyWith(phase: RevealPhase(p.player, visible: true));

      case HideRole():
        if (p is! RevealPhase || !p.visible) return this;
        if (p.player + 1 < players.length) {
          return copyWith(phase: RevealPhase(p.player + 1));
        }
        return copyWith(
          phase: narration ? const BriefingPhase() : const TeamPhase(),
        );

      case FinishBriefing():
        if (p is! BriefingPhase) return this;
        return copyWith(phase: const TeamPhase());

      case ToggleMember(:final player):
        if (p is! TeamPhase || player < 0 || player >= players.length) {
          return this;
        }
        if (team.contains(player)) {
          return copyWith(team: [...team]..remove(player));
        }
        if (team.length >= requiredTeamSize) return this;
        return copyWith(team: [...team, player]..sort());

      case SubmitTeam():
        if (p is! TeamPhase || team.length != requiredTeamSize) return this;
        return copyWith(phase: const VotePhase());

      case Vote(:final accepted):
        if (p is! VotePhase) return this;
        final newProposals = [
          ...proposals,
          Proposal(
            mission: mission,
            leader: leader,
            team: team,
            accepted: accepted,
          ),
        ];
        if (accepted) {
          return copyWith(
            proposals: newProposals,
            cards: const [],
            phase: const MissionPhase(0),
          );
        }
        final count = rejections + 1;
        if (count >= maxRejections) {
          return copyWith(
            proposals: newProposals,
            rejections: count,
            phase: const OverPhase(Role.infiltrator, EndReason.rejections),
          );
        }
        return copyWith(
          proposals: newProposals,
          rejections: count,
          leader: _nextLeader,
          team: const [],
          phase: const TeamPhase(),
        );

      case ShowMissionCard():
        if (p is! MissionPhase || p.visible) return this;
        return copyWith(phase: MissionPhase(p.turn, visible: true));

      case PlayCard(:final card):
        if (p is! MissionPhase || !p.visible) return this;
        // Agents of the network can only make an operation succeed.
        if (card == MissionCard.sabotage &&
            !players[team[p.turn]].isInfiltrator) {
          return this;
        }
        final played = [...cards, card];
        if (played.length < team.length) {
          return copyWith(cards: played, phase: MissionPhase(p.turn + 1));
        }
        final sabotages = played.where((c) => c == MissionCard.sabotage).length;
        final result = MissionResult(
          mission: mission,
          leader: leader,
          team: team,
          sabotages: sabotages,
          success: sabotages < requiredSabotages,
        );
        return copyWith(
          cards: const [],
          results: [...results, result],
          phase: ResultPhase(played..shuffle(random ?? Random())),
        );

      case FlipCard():
        if (p is! ResultPhase || p.allFlipped) return this;
        return copyWith(phase: ResultPhase(p.cards, flipped: p.flipped + 1));

      case Continue():
        if (p is! ResultPhase) return this;
        if (agentWins >= winsNeeded) {
          return copyWith(
            phase: const OverPhase(Role.agent, EndReason.missions),
          );
        }
        if (infiltratorWins >= winsNeeded) {
          return copyWith(
            phase: const OverPhase(Role.infiltrator, EndReason.missions),
          );
        }
        return copyWith(
          mission: mission + 1,
          rejections: 0,
          leader: _nextLeader,
          team: const [],
          phase: const TeamPhase(),
        );
    }
  }

  Map<String, Object?> toJson() => {
    'version': 1,
    'players': players.map((p) => p.toJson()).toList(),
    'narration': narration,
    'leader': leader,
    'mission': mission,
    'rejections': rejections,
    'team': team,
    'cards': cards.map((c) => c.name).toList(),
    'proposals': proposals.map((p) => p.toJson()).toList(),
    'results': results.map((r) => r.toJson()).toList(),
    'phase': phase.toJson(),
  };

  factory GameState.fromJson(Map<String, Object?> json) {
    if (json['version'] != 1) {
      throw const FormatException('Version de sauvegarde inconnue');
    }
    List<Map<String, Object?>> maps(String key) =>
        (json[key] as List).cast<Map<String, Object?>>();
    return GameState(
      players: maps('players').map(Player.fromJson).toList(),
      narration: json['narration'] as bool,
      leader: json['leader'] as int,
      mission: json['mission'] as int,
      rejections: json['rejections'] as int,
      team: (json['team'] as List).cast<int>(),
      cards: (json['cards'] as List)
          .map((c) => MissionCard.values.byName(c as String))
          .toList(),
      proposals: maps('proposals').map(Proposal.fromJson).toList(),
      results: maps('results').map(MissionResult.fromJson).toList(),
      phase: Phase.fromJson(json['phase'] as Map<String, Object?>),
    );
  }
}
