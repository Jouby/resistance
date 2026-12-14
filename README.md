# Infiltrés

Un jeu d'ambiance à rôles cachés pour 5 à 10 joueurs, sur **un seul téléphone**
qu'on se passe autour de la table. Les résistants du Réseau doivent réussir trois
opérations contre le Parti ; les infiltrés, cachés parmi eux, doivent en saboter
trois.

C'est la refonte complète de l'ancienne app Flutter de ce dépôt : même principe,
nouveau code, nouvel univers et nouveaux visuels. Les règles et ce qui a changé
par rapport à l'ancienne version sont détaillés dans
[docs/REGLES.md](docs/REGLES.md).

## Fonctionnalités

- 5 à 10 joueurs, prénoms mémorisés d'une partie à l'autre
- Distribution secrète des rôles, avec écran qui se cache tout seul
- Les infiltrés voient leurs complices, ou se reconnaissent pendant une
  narration vocale de « la nuit » (option)
- Meneur désigné au hasard puis rotation automatique
- Choix de l'équipe dans l'app, vote de la table, compteur de rejets (5 = défaite)
- Cartes Réussite / Sabotage jouées en secret, mélangées et retournées une à une
- Règle des 2 sabotages sur l'opération 4 à partir de 7 joueurs
- Historique des équipes et des opérations, révélation des rôles en fin de partie
- Partie sauvegardée automatiquement : on peut fermer l'app et reprendre

## Lancer le projet

Prérequis : [Flutter](https://docs.flutter.dev/get-started/install) 3.50 ou plus.

```sh
flutter pub get
flutter run            # sur un téléphone ou un émulateur branché
flutter run -d chrome  # version web, pratique pour tester
flutter test           # tests de la logique du jeu et de l'interface
```

## Organisation du code

```
lib/
  game/      règles et moteur du jeu (Dart pur, testé)
  services/  sauvegarde locale et narration vocale
  ui/        écrans, thème et visuels dessinés en code
test/        tests du moteur et de l'interface
```

Les polices Anton, Saira Stencil One et Archivo viennent de Google Fonts et sont
sous licence SIL Open Font License 1.1.

L'icône se régénère avec `dart run flutter_launcher_icons` à partir de
`assets/icon/icon.png`.
