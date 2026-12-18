# HSA PREDICT — Flutter Android
Application Flutter autonome, sans serveur. Logo et ballon repris de l’archive fournie.

## Compilation GitHub Actions
1. Décompresser cette archive.
2. Ajouter **tout le contenu** à la racine d’un dépôt GitHub (y compris `.github`).
3. Ouvrir Actions → Build HSA PREDICT APK → Run workflow (ou pousser sur main).
4. Après succès, ouvrir le run et télécharger l’artefact `HSA-PREDICT-Android-APK`.
5. Décompresser l’artefact pour obtenir `app-release.apk`.

Le workflow génère le dossier Android avec Flutter 3.29.3. L’APK utilise la signature de développement générée par Flutter : pour une distribution durable, configurer une clé de signature privée stable. Ne jamais publier une clé privée.

## Fonctionnalités
- 5 championnats et listes d’équipes reprises du ZIP (pas de vérification de saison).
- Saisie 1X2, double chance, BTTS et Over/Under 0,5 à 4,5.
- Ajustement Poisson / Dixon-Coles aux cotes, top 3, probabilités et paramètres.
- Historique local, saisie du score réel, statistiques.
- Interface sombre et verte adaptative. Fonctionne hors ligne.

## Limites
Les probabilités sont dérivées des cotes et ne constituent pas une garantie. Les équipes sont celles de la source et peuvent nécessiter une mise à jour. Pas de synchronisation ni de données sportives en direct. La compilation Android est effectuée par GitHub Actions ; elle n’a pas été exécutée dans cet environnement sans SDK Flutter.
