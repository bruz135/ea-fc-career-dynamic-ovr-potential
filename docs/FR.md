# Guide rapide · Carrière Manager FC 26

[Accueil](../README.md) · [Règles détaillées en anglais](RULES.md)

Les deux scripts ciblent la carrière masculine hors ligne sur PC, avec Live Editor. Ils interviennent au bilan annuel. La progression native du jeu continue pendant la saison.

## Commencer une carrière

1. Télécharge [FC26_1_Preparer.lua](../scripts/FC26_1_Preparer.lua) et [FC26_2_Appliquer.lua](../scripts/FC26_2_Appliquer.lua) depuis la même version du dépôt.
2. Dans le bureau du manager, exécute le premier script avec Live Editor. Vérifie que le message indique une initialisation réussie. Sauvegarde ensuite la partie pour conserver son identifiant.
3. Joue normalement. Garde ensemble les fichiers dont le nom commence par `FCD1_`. Le chemin apparaît dans le message du script.

Une première exécution en cours de carrière prend les valeurs du jour comme référence. Les évolutions antérieures sont inconnues. Le calendrier prévu va de juillet à juin.

## Terminer chaque saison

1. En mai ou juin, après le dernier match et avant de changer de saison, crée **une sauvegarde manuelle distincte**.
2. Relance le premier script et consulte le CSV dont le nom se termine par `_bilan.csv`. La colonne `variation_saison` compare la note finale au début de saison. La colonne `correction_OVR` la compare à la note actuelle du jeu. Un joueur passé de 80 à 84 dans FC et ajusté à 82 a gagné deux points sur sa saison.
3. Si le bilan te convient, lance le deuxième script sans changer de date ni modifier les joueurs. Il peut corriger les attributs de milliers de joueurs. Laisse le calcul se terminer.
4. Sauvegarde sur un nouvel emplacement, recharge cette sauvegarde puis relance le premier script le même jour. Vérifie le nombre de fiches différentes ou absentes. Garde la copie initiale tant que la persistance en jeu reste à confirmer.

## Éviter les confusions

- Si le script signale un échec d’écriture, quitte sans sauvegarder et recharge la copie. Les fichiers de suivi ne remplacent pas une sauvegarde du jeu.
- Conserve les fichiers de suivi avec leur partie. Avant de lancer deux simulations indépendantes issues de la même copie, règle `BRANCHE` différemment pour chaque simulation et garde la même valeur dans ses deux scripts. Ce réglage concerne la carrière. Les branches Git servent à conserver les versions du code.
- Si les statistiques manquent, le script limite la croissance native selon le dossier. Il ne crée aucune fausse note de match.
- Les scripts ont été testés dans un environnement Lua simulé. La compatibilité avec FC 27 et la persistance dans FC 26 restent à confirmer.

Le créateur du projet a défini les règles. ChatGPT et Codex ont participé à l’analyse, au code, aux tests et à la documentation. Le projet est public et aucune licence n’a été choisie.
