import 'package:material_ui/material_ui.dart';

import '../game/engine.dart';
import '../game/rules.dart';
import 'theme.dart';
import 'widgets.dart';

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget section(String title, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: stencil(22, spacing: 2)),
          const SizedBox(height: 6),
          Text(
            text,
            style: body(color: Palette.paper, weight: FontWeight.w400),
          ),
        ],
      ),
    );

    const cell = EdgeInsets.symmetric(vertical: 8);
    Widget head(String t) => Padding(
      padding: cell,
      child: Text(
        t,
        textAlign: TextAlign.center,
        style: label(color: Palette.paperMuted, size: 10, spacing: 1),
      ),
    );

    return Wall(
      title: 'CONSIGNES DU RÉSEAU',
      onHome: () => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Text('À LIRE PUIS\nÀ BRÛLER', style: anton(48, height: 1)),
          const SizedBox(height: 20),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Panel(
                    border: Palette.network,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const RoleIcon(role: Role.agent, size: 30),
                        const SizedBox(height: 8),
                        Text('RÉSISTANTS', style: stencil(20)),
                        Text(
                          'Réussir 3 opérations. Ne savent rien.',
                          style: body(size: 13),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    color: Palette.party,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const RoleIcon(
                          role: Role.infiltrator,
                          size: 30,
                          color: Palette.ink,
                        ),
                        const SizedBox(height: 8),
                        Text('INFILTRÉS', style: anton(22, color: Palette.ink)),
                        Text(
                          'En saboter 3. Se connaissent.',
                          style: body(size: 13, color: Palette.ink),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          section(
            'UNE OPÉRATION',
            '1. Le meneur choisit une équipe du nombre indiqué.\n'
                '2. Tout le monde vote en même temps, pouce levé ou baissé. '
                'À la majorité stricte l\'équipe part, sinon le meneur suivant propose.\n'
                '3. Chaque membre de l\'équipe joue en secret Réussite ou Sabotage. '
                'Les résistants ne peuvent que réussir.\n'
                '4. Un seul sabotage fait échouer l\'opération (deux pour l\'opération 4 '
                'à partir de 7 joueurs).',
          ),
          section(
            'FIN DE PARTIE',
            '3 opérations réussies : le Réseau gagne. 3 opérations sabotées, ou 5 équipes '
                'rejetées d\'affilée sur une même opération : les infiltrés gagnent.',
          ),
          Text('TAILLE DES ÉQUIPES', style: stencil(22, spacing: 2)),
          const SizedBox(height: 10),
          TornPaper(
            angle: 0.8,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
              child: Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  TableRow(
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Palette.ink, width: 3),
                      ),
                    ),
                    children: [
                      for (final h in [
                        'JOUEURS',
                        'INF.',
                        'OP. 1',
                        '2',
                        '3',
                        '4',
                        '5',
                      ])
                        head(h),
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
                            style: anton(20, color: Palette.ink),
                          ),
                        ),
                        Padding(
                          padding: cell,
                          child: Text(
                            '${infiltratorCount(n)}',
                            textAlign: TextAlign.center,
                            style: anton(20, color: Palette.party),
                          ),
                        ),
                        for (var m = 0; m < missionCount; m++)
                          Padding(
                            padding: cell,
                            child: Text(
                              '${teamSize(n, m)}${sabotagesNeeded(n, m) > 1 ? '*' : ''}',
                              textAlign: TextAlign.center,
                              style: anton(20, color: Palette.ink),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '* deux sabotages nécessaires',
            style: body(size: 12, color: Palette.danger),
          ),
        ],
      ),
    );
  }
}
