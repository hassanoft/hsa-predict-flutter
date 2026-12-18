# HSA PREDICT Flutter

Application Android Flutter de prédiction football. Projet compilable par GitHub Actions via `.github/workflows/android.yml`.

## Extension compétitions et statistiques

- Classification IFFHS 2025 intégrée pour les dix championnats indiqués dans le cahier des charges.
- Les listes de clubs déjà présentes sont conservées et explicitement marquées `teamsVerified: false` avec leur saison de référence `2025-2026`. Les cinq autres compétitions n'ont pas de clubs inventés : saisie manuelle des équipes.
- Championnats personnalisés persistés, noms normalisés pour éviter les doublons.
- Résultats validés stockés individuellement avec identifiant de championnat, saison, horodatage et prédiction initiale.
- Calcul indépendant des moyennes de championnat et statistiques des équipes depuis les scores validés.
- Validation définitive : pas de bouton de modification ou de suppression dans l'interface ; une seconde validation avec le même identifiant est rejetée.
- Stockage local via SharedPreferences. Aucune synchronisation multi-appareil ni sauvegarde cloud.

## Limites à connaître

- Le classement IFFHS 2025 est la classification de référence, il ne constitue pas une mesure de buts et n'influence pas les probabilités.
- Les clubs déjà présents dans `assets/leagues.json` ne sont pas déclarés vérifiés. Les listes officielles doivent être vérifiées et actualisées avant diffusion.
- Le moteur Poisson/Dixon-Coles existant continue d'ajuster ses paramètres à partir des cotes saisies. Les statistiques apprises localement sont calculées et consultables, mais ne sont pas encore injectées dans les lambdas de prédiction : cette intégration nécessite une phase de calibration et de backtest pour éviter de dégrader le modèle.
- Les analyses historiques sont conservées dans l'historique local. Les données validées sont également conservées dans le registre structuré `hsa_validated_matches_v2`.
- SharedPreferences n'est pas une base de données robuste pour un historique volumineux. Une migration SQLite/Drift ou vers le backend Python sera nécessaire pour une utilisation à grande échelle. La désinstallation ou l'effacement des données Android peut supprimer les données locales.

## Tests

Les tests unitaires de `test/championship_data_test.dart` couvrent les calculs de moyenne, l'isolation des championnats et saisons, la normalisation et le refus des validations multiples. Ils doivent être exécutés avec `flutter test` dans un environnement Flutter.

## Logos externes

Les URL de logos sont configurables depuis l'écran d'accueil avec le bouton **Logos**. Les URL sont enregistrées localement dans `SharedPreferences`, indépendamment de la saison. Les images sont affichées avec `Image.network` et un emblème de remplacement si le chargement échoue.

Le logo Bundesliga fourni est préconfiguré :
`https://assets.football-logos.cc/logos/germany/512x512/bundesliga.24d9c6f9.png`

Les URL des autres championnats et des clubs ne sont pas générées automatiquement : chaque URL doit être fournie depuis une adresse réelle vérifiée. Le chargement réseau requiert une connexion Internet. Flutter conserve un cache mémoire des images, mais cette version n'ajoute pas de cache disque tiers.

## Crédits et utilisation des logos

**Source des fichiers de logos : [football-logos.cc](https://football-logos.cc/).**

Les logos et emblèmes affichés restent la propriété de leurs détenteurs respectifs (clubs, ligues, fédérations ou autres ayants droit). football-logos.cc est crédité comme source des fichiers ; ce crédit ne signifie pas que le site détient les marques représentées ni qu'il accorde à HSA PREDICT une licence sur celles-ci.

HSA PREDICT est un projet indépendant. Il n'est ni affilié, ni approuvé, ni sponsorisé par les clubs, ligues ou fédérations représentés.

Les logos sont actuellement prévus pour un usage personnel et informatif dans cette application. L'attribution de la source ne transfère aucun droit de propriété intellectuelle et ne constitue pas une autorisation d'utilisation commerciale. Avant toute commercialisation, publication promotionnelle ou diffusion à des tiers, il faudra vérifier les conditions de la source et obtenir les autorisations nécessaires auprès des détenteurs des marques, ou remplacer les logos par des visuels originaux dont HSA PREDICT détient les droits.

Le crédit et le lien vers football-logos.cc sont également visibles dans l'écran **À propos** de l'application.
