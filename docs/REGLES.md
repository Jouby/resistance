# Infiltrés — règles et fonctionnalités

Ce document reprend les règles implémentées dans l'ancienne application Flutter
(v1.0.0, dont le code est remplacé par cette refonte et reste consultable dans
l'historique git) et décrit ce que fait la nouvelle version.

Le jeu garde les mêmes mécaniques, mais avec un univers, un nom, des textes et
des visuels originaux : le **Réseau** clandestin mène des opérations contre le
**Parti**, et des **Infiltrés** au service du Parti tentent de les saboter.

| Ancienne app      | Nouvelle app          |
| ----------------- | --------------------- |
| Résistant         | Résistant (le Réseau) |
| Espion / terroriste | Infiltré (le Parti) |
| Mission           | Opération             |
| Carte « Échec »   | Carte « Sabotage »    |

## 1. Ce que faisait l'ancienne app

- **Un seul téléphone** qu'on se passe (pas de réseau, pas de compte).
- Choix du **nombre de joueurs : 5 à 10**, puis du type de partie (seul
  « CLASSIQUE » existait), puis affichage de la répartition des rôles.
- **Découverte des rôles** : « Passer le téléphone au JOUEUR n », puis le rôle
  s'affiche avec une barre de progression qui cache l'écran au bout de 5 s.
- **Phase « nuit » à voix haute** (synthèse vocale fr-FR) : tout le monde ferme
  les yeux, les espions se reconnaissent pendant un compte à rebours de 5 à 1,
  puis tout le monde rouvre les yeux.
- **Phase mission** : piste des scores, taille de l'équipe et nombre d'échecs
  nécessaires. Le meneur compose l'équipe autour de la table, la table vote à
  main levée et on saisit « Équipe acceptée » ou « Équipe rejetée ». Le
  compteur de rejets part de 5 à chaque mission ; à 0, les espions gagnent.
- **Vote de mission** : le téléphone passe à chaque participant, qui choisit
  secrètement « Échec » ou « Réussite », puis on affiche le nombre de chaque.
- **Fin de partie** : 3 missions réussies → les résistants gagnent ; 3 missions
  échouées (ou 5 rejets) → les espions gagnent.

### Écarts relevés dans l'ancien code

- **Table à 7 joueurs** : l'ancienne app demandait 2-3-3-**5**-4 joueurs, avec
  2 échecs requis sur la mission 4. Les règles de référence donnent
  2-3-3-**4**-4 (2 échecs requis sur la 4ᵉ). La nouvelle app utilise 2-3-3-4-4.
- Un résistant pouvait jouer « Échec ». La nouvelle app l'interdit : seuls les
  Infiltrés peuvent saboter.
- Le meneur n'était pas suivi par l'app. La nouvelle app désigne un premier
  meneur au hasard puis le fait tourner dans l'ordre des joueurs.
- Les rôles n'étaient pas mémorisés (et une fermeture de l'app perdait la
  partie). La nouvelle app sauvegarde la partie en cours sur le téléphone.

## 2. Règles de la nouvelle app

### Répartition des rôles

| Joueurs | 5 | 6 | 7 | 8 | 9 | 10 |
| ------- | - | - | - | - | - | -- |
| Résistants | 3 | 4 | 4 | 5 | 6 | 6 |
| Infiltrés | 2 | 2 | 3 | 3 | 3 | 4 |

### Taille des équipes par opération

| Joueurs | Op. 1 | Op. 2 | Op. 3 | Op. 4 | Op. 5 |
| ------- | ----- | ----- | ----- | ----- | ----- |
| 5  | 2 | 3 | 2 | 3 | 3 |
| 6  | 2 | 3 | 4 | 3 | 4 |
| 7  | 2 | 3 | 3 | 4\* | 4 |
| 8  | 3 | 4 | 4 | 5\* | 5 |
| 9  | 3 | 4 | 4 | 5\* | 5 |
| 10 | 3 | 4 | 4 | 5\* | 5 |

\* À partir de 7 joueurs, l'opération 4 n'échoue qu'avec **2 sabotages**.
Partout ailleurs, un seul sabotage suffit.

### Déroulé d'une partie

1. **Préparation** : nombre de joueurs et prénoms (facultatifs).
2. **Découverte des rôles** : le téléphone passe de main en main. Chacun voit
   son rôle en privé ; les Infiltrés voient aussi le nom des autres Infiltrés.
   L'écran se cache tout seul après quelques secondes.
3. **Briefing (facultatif)** : narration vocale de la « nuit » comme dans
   l'ancienne app. Si on l'active, les Infiltrés ne voient pas leurs complices à
   l'écran et doivent se reconnaître les yeux ouverts pendant la narration.
4. **Opération** (jusqu'à 5) :
   1. Le meneur choisit l'équipe dans l'app (le nombre exact est imposé).
   2. Toute la table vote à voix haute ou à main levée. On saisit le résultat.
   3. Équipe rejetée : le rôle de meneur passe au joueur suivant. Au **5ᵉ rejet**
      d'affilée sur la même opération, les Infiltrés gagnent.
   4. Équipe acceptée : chaque membre reçoit le téléphone et joue en secret
      « Réussite » ou « Sabotage » (les résistants ne peuvent que réussir).
   5. Les cartes sont mélangées puis retournées une à une.
5. **Victoire** : 3 opérations réussies → le Réseau gagne ; 3 opérations
   sabotées ou 5 rejets → les Infiltrés gagnent. Tous les rôles sont alors
   révélés, avec l'historique des opérations.

## 3. Choix techniques

- **Flutter** (3.50, Dart 3.14), comme l'ancienne app, avec une base repartie
  de zéro : Android et iOS, plus une version web pour tester vite.
- La logique du jeu est pure et sans Flutter (`lib/game/`) : un état immuable,
  des actions, et `GameState.apply` qui refuse tout coup illégal. Elle est
  couverte par des tests (`flutter test`).
- L'interface (`lib/ui/`) ne fait qu'afficher l'état et envoyer des actions.
- La partie en cours, les prénoms et le réglage de narration sont sauvegardés
  avec `shared_preferences`. Une partie rouverte ne réaffiche jamais un écran
  secret (rôle ou carte) laissé ouvert.
- Narration avec `flutter_tts` (voix fr-FR), le texte reste affiché à l'écran
  si le téléphone n'a pas de voix.
- Direction artistique « Affiches placardées » (spec :
  `design/direction-E-affiches-placardees.md` du projet) : mur de béton,
  affiches du Parti en rouge, noir et crème, réponses du Réseau au pochoir
  vert kaki. Polices Anton, Saira Stencil One et Archivo (Google Fonts, licence
  SIL OFL 1.1) embarquées dans `assets/fonts/`.
- Affiches, icônes de camp (œil, antenne) et icône d'app dessinées en code :
  aucune image de l'ancienne app ni du jeu de société d'origine.
