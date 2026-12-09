import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:infiltres/game/engine.dart';
import 'package:infiltres/game/rules.dart';

List<String> names(int n) => [for (var i = 1; i <= n; i++) 'P$i'];

GameState run(GameState s, List<GameAction> actions) =>
    actions.fold(s, (state, a) => state.apply(a, random: Random(1)));

GameState revealAll(GameState s) {
  for (var i = 0; i < s.players.length; i++) {
    s = run(s, const [ShowRole(), HideRole()]);
  }
  return s;
}

GameState pickTeam(GameState s, List<int> members) =>
    run(s, [for (final m in members) ToggleMember(m), const SubmitTeam()]);

GameState playMission(GameState s, {required bool sabotage}) {
  for (final member in s.team) {
    final card = sabotage && s.players[member].isInfiltrator
        ? MissionCard.sabotage
        : MissionCard.success;
    s = run(s, [const ShowMissionCard(), PlayCard(card)]);
  }
  return s;
}

List<int> indexesOf(GameState s, Role role) => [
  for (var i = 0; i < s.players.length; i++)
    if (s.players[i].role == role) i,
];

void main() {
  group('rules tables', () {
    test('splits roles like the original app', () {
      expect([5, 6, 7, 8, 9, 10].map(infiltratorCount), [2, 2, 3, 3, 3, 4]);
      expect([5, 6, 7, 8, 9, 10].map(agentCount), [3, 4, 4, 5, 6, 6]);
    });

    test('needs two sabotages on operation 4 from 7 players', () {
      expect(sabotagesNeeded(6, 3), 1);
      expect(sabotagesNeeded(7, 3), 2);
      expect(sabotagesNeeded(10, 3), 2);
      expect(sabotagesNeeded(10, 4), 1);
    });

    test('never asks for a team bigger than the table', () {
      teamSizes.forEach((players, sizes) {
        expect(sizes, hasLength(missionCount));
        for (final size in sizes) {
          expect(size, lessThanOrEqualTo(players));
        }
      });
    });

    test('rejects unsupported table sizes', () {
      expect(() => GameState.create(names(4)), throwsArgumentError);
      expect(() => GameState.create(names(11)), throwsArgumentError);
    });
  });

  group('game flow', () {
    test('deals the right roles and fills in blank names', () {
      final game = GameState.create([
        'Ana',
        ' ',
        'Léo',
        'Max',
        'Zoé',
        'Tom',
        'Eva',
      ]);
      expect(game.players.where((p) => p.isInfiltrator), hasLength(3));
      expect(game.players[1].name, 'Joueur 2');
    });

    test('lets infiltrators know each other but tells agents nothing', () {
      final game = GameState.create(names(8));
      for (var i = 0; i < 8; i++) {
        expect(
          game.accomplicesOf(i),
          hasLength(game.players[i].isInfiltrator ? 2 : 0),
        );
      }
    });

    test('goes to the briefing only when narration is on', () {
      expect(revealAll(GameState.create(names(5))).phase, isA<TeamPhase>());
      expect(
        revealAll(GameState.create(names(5), narration: true)).phase,
        isA<BriefingPhase>(),
      );
    });

    test('enforces team size', () {
      var s = revealAll(GameState.create(names(5)));
      s = run(s, const [ToggleMember(0), SubmitTeam()]);
      expect(s.phase, isA<TeamPhase>());
      s = run(s, const [ToggleMember(1), ToggleMember(2)]);
      expect(s.team, [0, 1]);
      expect(run(s, const [SubmitTeam()]).phase, isA<VotePhase>());
    });

    test('rotates the leader on rejection and infiltrators win on the 5th', () {
      var s = revealAll(GameState.create(names(5)));
      final first = s.leader;
      for (var i = 0; i < 4; i++) {
        s = run(pickTeam(s, [0, 1]), const [Vote(accepted: false)]);
      }
      expect(s.leader, (first + 4) % 5);
      expect(s.rejections, 4);
      s = run(pickTeam(s, [0, 1]), const [Vote(accepted: false)]);
      final over = s.phase as OverPhase;
      expect(over.winner, Role.infiltrator);
      expect(over.reason, EndReason.rejections);
    });

    test('stops agents from sabotaging', () {
      var s = revealAll(GameState.create(names(5)));
      final agent = indexesOf(s, Role.agent).first;
      s = run(pickTeam(s, [agent, agent == 0 ? 1 : 0]), const [
        Vote(accepted: true),
      ]);
      while (s.team[(s.phase as MissionPhase).turn] != agent) {
        s = run(s, const [ShowMissionCard(), PlayCard(MissionCard.success)]);
      }
      s = run(s, const [ShowMissionCard()]);
      expect(
        identical(s.apply(const PlayCard(MissionCard.sabotage)), s),
        isTrue,
      );
    });

    test(
      'resets rejections between operations and agents win after 3 successes',
      () {
        var s = revealAll(GameState.create(names(5)));
        s = run(pickTeam(s, [0, 1]), const [Vote(accepted: false)]);
        for (var m = 0; m < 3; m++) {
          s = run(
            pickTeam(s, [0, 1, 2, 3, 4].sublist(0, teamSizes[5]![m])),
            const [Vote(accepted: true)],
          );
          s = playMission(s, sabotage: false);
          expect(s.phase, isA<ResultPhase>());
          s = run(s, const [Continue()]);
          if (m < 2) expect(s.rejections, 0);
        }
        expect(s.agentWins, 3);
        expect((s.phase as OverPhase).winner, Role.agent);
      },
    );

    test('a single sabotage does not fail operation 4 at 7 players', () {
      var s = revealAll(GameState.create(names(7)));
      final spies = indexesOf(s, Role.infiltrator);
      final agents = indexesOf(s, Role.agent);
      final plans = [
        ([spies[0], agents[0]], true),
        ([agents[0], agents[1], agents[2]], false),
        ([agents[0], agents[1], agents[2]], false),
      ];
      for (final (team, sabotage) in plans) {
        s = run(pickTeam(s, team), const [Vote(accepted: true)]);
        s = run(playMission(s, sabotage: sabotage), const [Continue()]);
      }
      expect((s.agentWins, s.infiltratorWins), (2, 1));
      s = run(pickTeam(s, [spies[0], agents[0], agents[1], agents[2]]), const [
        Vote(accepted: true),
      ]);
      s = playMission(s, sabotage: true);
      expect(s.results.last.sabotages, 1);
      expect(s.results.last.success, isTrue);
      s = run(s, const [Continue()]);
      expect((s.phase as OverPhase).winner, Role.agent);
    });

    test('three sabotaged operations make infiltrators win', () {
      var s = revealAll(GameState.create(names(6)));
      final spy = indexesOf(s, Role.infiltrator).first;
      final agents = indexesOf(s, Role.agent);
      for (var m = 0; m < 3; m++) {
        final team = [spy, ...agents.take(teamSizes[6]![m] - 1)];
        s = run(pickTeam(s, team), const [Vote(accepted: true)]);
        s = run(playMission(s, sabotage: true), const [Continue()]);
      }
      final over = s.phase as OverPhase;
      expect(
        (over.winner, over.reason),
        (Role.infiltrator, EndReason.missions),
      );
    });

    test('survives a save and reload mid-game', () {
      var s = revealAll(GameState.create(names(6), narration: true));
      s = run(s, const [FinishBriefing()]);
      s = run(pickTeam(s, [0, 1]), const [Vote(accepted: false)]);
      s = run(pickTeam(s, [2, 3]), const [
        Vote(accepted: true),
        ShowMissionCard(),
      ]);
      final copy = GameState.fromJson(
        jsonDecode(jsonEncode(s.toJson())) as Map<String, Object?>,
      );
      expect(jsonEncode(copy.toJson()), jsonEncode(s.toJson()));
    });
  });
}
