/// Table rules of the game: player counts, roles and team sizes.
library;

const int minPlayers = 5;
const int maxPlayers = 10;
const int missionCount = 5;
const int winsNeeded = 3;
const int maxRejections = 5;

/// Number of infiltrators for each table size.
const Map<int, int> infiltratorsByPlayers = {
  5: 2,
  6: 2,
  7: 3,
  8: 3,
  9: 3,
  10: 4,
};

/// Team size for each of the five operations, by table size.
const Map<int, List<int>> teamSizes = {
  5: [2, 3, 2, 3, 3],
  6: [2, 3, 4, 3, 4],
  7: [2, 3, 3, 4, 4],
  8: [3, 4, 4, 5, 5],
  9: [3, 4, 4, 5, 5],
  10: [3, 4, 4, 5, 5],
};

void checkPlayerCount(int count) {
  if (count < minPlayers || count > maxPlayers) {
    throw ArgumentError.value(
      count,
      'count',
      'Le jeu se joue de $minPlayers à $maxPlayers joueurs',
    );
  }
}

int infiltratorCount(int players) {
  checkPlayerCount(players);
  return infiltratorsByPlayers[players]!;
}

int agentCount(int players) => players - infiltratorCount(players);

int teamSize(int players, int mission) {
  checkPlayerCount(players);
  return teamSizes[players]![mission];
}

/// Sabotages needed to make an operation fail: 2 on the 4th one from 7 players up.
int sabotagesNeeded(int players, int mission) {
  checkPlayerCount(players);
  return players >= 7 && mission == 3 ? 2 : 1;
}
