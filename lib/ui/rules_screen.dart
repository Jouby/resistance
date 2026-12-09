import 'package:material_ui/material_ui.dart';

import '../game/engine.dart';
import '../game/rules.dart';
import 'theme.dart';
import 'widgets.dart';

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget section(String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.titleLarge?.copyWith(color: Palette.signal)),
          const SizedBox(height: 6),
          Text(body, style: text.bodyLarge?.copyWith(height: 1.5)),
        ],
      ),
    );

    const cell = EdgeInsets.symmetric(vertical: 8);
    return Backdrop(
      title: 'RÈGLES',
      onHome: () => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              RoleBadge(role: Role.agent, size: 90),
              RoleBadge(role: Role.infiltrator, size: 90),
            ],
          ),
          const SizedBox(height: 20),
          section(
            'Deux camps',
            'Les agents du Réseau veulent réussir 3 opérations. Les infiltrés, '
                'cachés parmi eux, veulent en saboter 3. Les infiltrés se connaissent, '
                'les agents ne savent rien.',
          ),
          section(
            'Une opération',
            '1. Le meneur choisit une équipe du nombre indiqué.\n'
                '2. Tout le monde vote en même temps, pouce levé ou baissé. '
                'À la majorité stricte l\'équipe part, sinon le meneur suivant propose.\n'
                '3. Chaque membre de l\'équipe joue en secret Réussite ou Sabotage. '
                'Les agents ne peuvent que réussir.\n'
                '4. Un seul sabotage fait échouer l\'opération (deux pour l\'opération 4 '
                'à partir de 7 joueurs).',
          ),
          section(
            'Fin de partie',
            '3 opérations réussies : le Réseau gagne. 3 opérations sabotées, ou 5 équipes '
                'rejetées d\'affilée sur une même opération : les infiltrés gagnent.',
          ),
          Text(
            'Taille des équipes',
            style: text.titleLarge?.copyWith(color: Palette.signal),
          ),
          const SizedBox(height: 8),
          Panel(
            child: Table(
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                  children: [
                    for (final h in [
                      'Joueurs',
                      'Inf.',
                      'Op. 1',
                      '2',
                      '3',
                      '4',
                      '5',
                    ])
                      Padding(
                        padding: cell,
                        child: Text(
                          h,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Palette.muted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
                for (var n = minPlayers; n <= maxPlayers; n++)
                  TableRow(
                    children: [
                      Padding(
                        padding: cell,
                        child: Text(
                          '$n',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Padding(
                        padding: cell,
                        child: Text(
                          '${infiltratorCount(n)}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Palette.infiltrator),
                        ),
                      ),
                      for (var m = 0; m < missionCount; m++)
                        Padding(
                          padding: cell,
                          child: Text(
                            '${teamSize(n, m)}${sabotagesNeeded(n, m) > 1 ? '*' : ''}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '* deux sabotages nécessaires',
            style: text.bodySmall?.copyWith(color: Palette.signal),
          ),
        ],
      ),
    );
  }
}
