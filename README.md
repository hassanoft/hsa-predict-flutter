# HSA PREDICT Flutter

Application Android Flutter de prédiction football, avec stockage local.

## Compétitions et clubs

Les dix compétitions sont présentées dans l'ordre du classement IFFHS 2025 retenu pour le projet (il s'agit d'un classement IFFHS, pas d'un classement FIFA des ligues) :

1. Premier League — Angleterre
2. La Liga — Espagne
3. Brasileirão Série A — Brésil
4. Serie A — Italie
5. Bundesliga — Allemagne
6. Ligue 1 — France
7. Primeira Liga — Portugal
8. Liga Profesional — Argentine
9. Eredivisie — Pays-Bas
10. Categoría Primera A — Colombie

Les listes de clubs sont renseignées pour la saison de référence affichée dans `assets/leagues.json`. Les compétitions européennes utilisent la saison 2026-2027 ; les compétitions brésilienne, argentine et colombienne utilisent l'année civile 2026. Les saisons de statistiques restent indépendantes : elles ne sont jamais fusionnées.

Les autres championnats du monde peuvent être ajoutés manuellement depuis l'application. Les équipes domicile et extérieur peuvent être saisies sans API.

## Statistiques et calibration progressive

- Chaque résultat réel doit être saisi puis validé définitivement.
- Le registre conserve l'identifiant du match, l'identifiant du championnat, la saison, le score validé, la date du match et la prédiction initiale.
- Une seconde validation du même identifiant de match est refusée.
- Les moyennes du championnat (buts par match, buts de l'équipe à domicile et de l'équipe à l'extérieur) sont calculées à partir des résultats validés de cette compétition et de cette saison.
- Les moyennes des 5 et 10 derniers matchs sont ordonnées selon la date du match, pas selon la date à laquelle le score a été saisi.
- Les statistiques des équipes distinguent domicile et extérieur : matchs joués, victoires/nuls/défaites, buts marqués/encaissés, moyennes et forme récente.
- Les statistiques validées de la même compétition et de la même saison alimentent désormais un prior statistique faible dans l'optimisation des lambdas Poisson. Son poids augmente progressivement avec le nombre de résultats validés et reste plafonné ; les cotes gardent le rôle principal.
- Aucun résultat d'une autre compétition ou saison n'est réutilisé. Les prédictions déjà enregistrées ne sont pas recalculées après une validation ultérieure.
- Le seuil de 30 résultats est un indicateur de volume minimal, pas une preuve de calibration statistique.

## Limites statistiques

Le prior est une première intégration prudente, pas un modèle déjà calibré ou validé par backtest. Les résultats entrés manuellement peuvent être incomplets ou biaisés. Il faudra mesurer les performances sur des périodes hors échantillon avant d'augmenter son poids. Aucune prédiction n'est garantie.

Les moyennes de championnat affichées sont apprises à partir des scores validés par l'utilisateur. Tant qu'aucun résultat n'est enregistré pour une compétition/saison, l'application indique que les données sont insuffisantes et n'invente pas de moyenne historique.

## Stockage

Les compétitions personnalisées, les résultats validés et les URL de logos sont stockés localement via `SharedPreferences`. Il n'y a pas de synchronisation cloud. Une désinstallation ou l'effacement des données Android peut supprimer les données locales. Pour un historique volumineux, une migration SQLite/Drift sera préférable.

## Logos externes

Les URL des logos sont configurables depuis l'écran d'accueil avec le bouton **Logos**. Elles sont enregistrées localement. Le logo Bundesliga fourni par l'utilisateur est préconfiguré :

`https://assets.football-logos.cc/logos/germany/512x512/bundesliga.24d9c6f9.png`

Les autres URL de logos ne sont pas inventées ni générées à partir des noms de clubs : chaque URL doit être vérifiée avant d'être ajoutée. Le chargement réseau nécessite une connexion Internet.

## Crédits et utilisation des logos

**Source des fichiers de logos : [football-logos.cc](https://football-logos.cc/).**

Les logos et emblèmes restent la propriété de leurs détenteurs respectifs (clubs, ligues et fédérations). football-logos.cc est crédité comme source des fichiers ; ce crédit ne signifie pas que le site détient les marques représentées ni qu'il accorde à HSA PREDICT une licence sur celles-ci.

HSA PREDICT est un projet indépendant, non affilié, non approuvé et non sponsorisé par les clubs, ligues ou fédérations représentés. L'attribution ne confère aucun droit commercial. Avant toute commercialisation ou diffusion promotionnelle, il faudra vérifier les conditions de la source et obtenir les autorisations nécessaires auprès des détenteurs des marques, ou remplacer les logos par des visuels originaux dont HSA PREDICT détient les droits.

## Tests

Les tests couvrent notamment les moyennes exactes, l'isolation des compétitions et saisons, les statistiques domicile/extérieur, le prior, le refus des doubles validations et la persistance locale. Ils doivent être exécutés avec `flutter test` dans un environnement Flutter. La compilation et les tests ne sont pas déclarés réussis tant qu'ils n'ont pas été exécutés.

## Références pour les listes de clubs

- Classement des ligues IFFHS 2025 : https://www.iffhs.com/posts/4862
- Premier League 2026-2027 : https://www.premierleague.com/en/news/4365156
- La Liga 2026-2027 : https://www.laliga.com/laliga-easports/clubes
- Brasileirão Série A 2026 : https://www.cbf.com.br/futebol-brasileiro/times/campeonato-brasileiro/serie-a/2026
- Serie A 2026-2027 : https://www.legaseriea.it/serie-a/statistiche/clubs
- Bundesliga 2026-2027 : https://www.bundesliga.com/en/bundesliga/clubs
- Ligue 1 2026-2027 : https://ligue1.com/en/calendar/ligue1
- Primeira Liga 2026-2027 : https://www.ligaportugal.pt/competicao/854/liga-portugal-betclic/20262027
- Liga Profesional 2026 : https://www.ligaprofesional.ar/wp-content/uploads/2026/01/Reglamento-Torneos-LPF-Primera-2026.pdf
- Eredivisie : https://eredivisie.nl/competitie/clubs/
- Categoría Primera A 2026 : https://acolfutpro.org/wp-content/uploads/2026/05/REGLAMENTO-LIGA-2026-V12.pdf
