[English](../../CONTRIBUTING.md) · [中文](../zh/CONTRIBUTING.md) · [हिन्दी](../hi/CONTRIBUTING.md) · [Español](../es/CONTRIBUTING.md) · **Français** · [العربية](../ar/CONTRIBUTING.md) · [Русский](../ru/CONTRIBUTING.md)

# Contribuer à acits_flutter

Merci de l'intérêt que vous portez à contribuer à **acits_flutter** — le client mobile Flutter pour [acits.ru](https://acits.ru), un logiciel libre et open-source pour le suivi des animaux au sein d'un refuge animalier.

Ce projet est distribué sous **licence MIT**. En contribuant, vous acceptez que vos contributions soient distribuées sous les mêmes termes.

Dépôt : [github.com/aiserrock/acits-flutter](https://github.com/aiserrock/acits-flutter)

---

## Table des matières

- [Prérequis](#prerequisites)
- [Configuration du projet](#project-setup)
- [Modèle de branches](#branching-model)
- [Messages de commit](#commit-messages)
- [Normes de codage](#coding-standards)
- [Localisation](#localisation)
- [Tests](#testing)
- [Liste de vérification avant PR](#pre-pr-checklist)
- [Ouvrir une pull request](#opening-a-pull-request)
- [Signaler des bugs](#reporting-bugs)

---

## Prérequis

La chaîne d'outils est figée via **FVM** (Flutter Version Management) grâce au fichier `.fvmrc` à la racine du dépôt.

| Outil | Version |
| --- | --- |
| Flutter | 3.50.0 |
| Dart | 3.14.0 |
| FVM | dernière version stable |

Installez FVM et le SDK figé :

```bash
dart pub global activate fvm
fvm install
```

Préfixez toujours les commandes Flutter et Dart par `fvm` afin d'utiliser le SDK figé :

```bash
fvm flutter <command>
fvm dart <command>
```

Une chaîne d'outils Android et/ou iOS fonctionnelle (Android Studio / Xcode) est également nécessaire pour compiler et exécuter l'application.

---

## Configuration du projet

1. **Forkez** le dépôt sur GitHub et **clonez** votre fork :

   ```bash
   git clone git@github.com:<your-username>/acits-flutter.git
   cd acits-flutter
   ```

2. **Ajoutez le remote upstream** afin de pouvoir synchroniser votre fork :

   ```bash
   git remote add upstream git@github.com:aiserrock/acits-flutter.git
   ```

   > **Les étapes 3 et 4 en une seule commande.** `tool/bootstrap.sh` installe le SDK épinglé, copie les modèles de configuration manquants et récupère les dépendances. Le script peut être relancé : les fichiers de configuration existants ne sont pas modifiés.
   >
   > ```bash
   > tool/bootstrap.sh            # --hooks: pre-commit format check
   > ```

3. **Récupérez les dépendances :**

   ```bash
   fvm flutter pub get
   ```

4. **Copiez les modèles de configuration d'exemple.** Les fichiers de configuration Firebase sont exclus du dépôt (gitignore) ; copiez les modèles `*.example` et renseignez vos propres identifiants :

   ```bash
   # Android — par variante (flavour), un fichier par variante :
   cp android/app/src/dev/google-services.json.example android/app/src/dev/google-services.json
   cp android/app/src/prod/google-services.json.example android/app/src/prod/google-services.json
   # iOS
   cp ios/flavors/dev/GoogleService-Info.plist.example ios/flavors/dev/GoogleService-Info.plist
   cp ios/flavors/prod/GoogleService-Info.plist.example ios/flavors/prod/GoogleService-Info.plist
   ```

   > Le fichier `key.properties.example` sous `android/keystore/` suit le même modèle si vous devez configurer la signature en local.

5. **Générez le code.** Deux passes indépendantes : `build_runner` pour l'injection de dépendances (injectable), les ressources et le JSON, et séparément `melos genapi` pour le client de l'API (nécessaire uniquement quand `doc/api/openapi.json` change ; le client généré est versionné) :

   ```bash
   fvm dart run build_runner build --delete-conflicting-outputs
   melos genapi
   ```

6. **Lancez l'application.** Deux variantes (flavours) existent, chacune avec son propre point d'entrée :

   ```bash
   # variante dev
   fvm flutter run -t test/dev/main.dart --flavor dev

   # variante prod
   fvm flutter run -t lib/main.dart --flavor prod
   ```

---

## Modèle de branches

Nous suivons un modèle de branches de type **git-flow** :

| Branche | Rôle |
| --- | --- |
| `main` | Code stable, prêt pour la production. Toujours déployable. Ne ciblez jamais directement cette branche avec une PR. |
| `develop` | Branche d'intégration où arrivent les fonctionnalités. Toutes les contributions ciblent `develop`. |
| `feature/*` | Fonctionnalités et corrections individuelles, créées à partir de `develop`. |

Créez votre branche à partir de `develop` :

```bash
git fetch upstream
git checkout develop
git merge upstream/develop
git checkout -b feature/short-descriptive-name
```

Les pull requests sont toujours ouvertes **contre `develop`**, jamais contre `main`.

---

## Messages de commit

Nous utilisons les [**Conventional Commits**](https://www.conventionalcommits.org/). Chaque message de commit a la forme :

```
<type>(<optional scope>): <description>
```

Types courants :

| Type | Signification |
| --- | --- |
| `feat` | Une nouvelle fonctionnalité. |
| `fix` | Une correction de bug. |
| `refactor` | Un changement de code qui ne corrige pas de bug et n'ajoute pas de fonctionnalité. |
| `docs` | Documentation uniquement. |
| `test` | Ajout ou correction de tests. |
| `chore` | Processus de build, outillage ou changements de dépendances. |
| `style` | Changements de formatage sans impact sur le code. |

Exemples :

```text
feat(animals): add photo gallery to animal detail screen
fix(auth): handle expired token on cold start
docs: update contributing guide for FVM 3.50
```

---

## Normes de codage

- **La longueur de ligne est de 120** (et non 80, la valeur par défaut de Dart). Formatez chaque modification :

  ```bash
  fvm dart format -l 120 lib test
  ```

- **La gestion d'état utilise `flutter_bloc`** avec le `DataState<T>` scellé partagé du paquet `util`, rendu via `DataStateBuilder`. Les Cubits émettent via `safeEmit` (extension de `util`) pour ne pas émettre après la fermeture. Les formulaires utilisent `formz` ; les modèles utilisent `equatable`. `freezed` n'est pas utilisé.

- **Les events et states sont des classes scellées (sealed classes).** Lorsqu'un BLoC complet est utilisé, définissez ses events et states comme des classes scellées attachées au fichier du bloc. Préférez un Cubit avec `DataState<T>` pour les écrans simples de type requête/réponse.

- **La navigation utilise `go_router`** avec une interface `RouterService` par fonctionnalité : une fonctionnalité n'importe jamais go_router ni les routes de l'application ; `shell` implémente son contrat et l'injecte. Les routes portent les identifiants dans **le chemin et la query, pas dans `extra`** : l'écran doit pouvoir être reconstruit après un rechargement de la page ou à l'ouverture d'un lien collé. N'utilisez pas d'appels impératifs à `Navigator` ni de routes nommées.

- **L'injection de dépendances utilise `get_it` + `injectable` 3.** `initDi()` s'exécute dans le pipeline de démarrage `AppTask`, avant `runApp`. Relancez `build_runner` après toute modification d'une annotation `@injectable`. **N'enregistrez pas les Cubits/BLoCs dans le conteneur DI** — fournissez-les via `BlocProvider` au niveau du widget d'écran et passez-leur leurs dépendances par le constructeur. `getIt` n'est lu que là où les écrans sont assemblés (les builders du routeur dans `modules/shell`), jamais dans un Cubit ou un widget.

- **Le réseau utilise un seul client dio derrière une couche de ports et d'adaptateurs** dans `modules/base/core` (la moitié `api/`). Les fonctionnalités et les dépôts dépendent d'interfaces `<Feature>ApiPort` qui manipulent nos propres DTO (`modules/base/core/lib/api/ports/dto/`) ; le client généré par `swagger_parser` vit uniquement dans `modules/base/core/lib/api/adapters/` et ne remonte jamais. Les dépôts convertissent les DTO en entités du domaine et renvoient `Result<Failure, T>`. Il n'y a pas de Chopper. Ne modifiez jamais manuellement les fichiers générés. Pour les DTO écrits à la main, utilisez `@JsonSerializable` avec `part '<name>.g.dart';`.

- **Le stockage** passe par les wrappers de `modules/app_services` (`PreferenceStorage`, `AuthRepository`, noms de clés dans `StorageKeys`) autour de `flutter_secure_storage` et `shared_preferences`. Les noms de clés sont le format des données sur les appareils ayant une version publiée : lisez `doc/storage.md` avant d'en renommer une. N'appelez pas `SharedPreferences.getInstance()` directement depuis les fonctionnalités.

- **Préférez les imports `package:`** (`package:<module>/...`) aux imports relatifs. Chaque module expose un seul fichier barrel, `<module>.dart`, et les autres paquets n'importent que celui-ci ; le `src/` d'un autre paquet est interdit.

- **Les commentaires de documentation sont rédigés en russe** afin de rester cohérents avec le reste de la base de code.

### Structure du projet

```text
acits_flutter/
├── lib/                  # application racine : point d'entrée, pipeline de démarrage AppTask, composition de l'injection
│   └── di/               # conteneur get_it + injectable
├── test/dev/             # point d'entrée du flavor dev et outils de débogage (hors de lib/)
└── modules/
    ├── base/             # paquets de base, un dossier chacun :
    │   ├── util/         # Result/Failure, DataState, AppTask, journalisation
    │   ├── network/      # client dio et intercepteurs
    │   ├── core/         # domain/ (entités partagées, interfaces de dépôt) + api/ (ports, nos DTO, adaptateur swagger_parser)
    │   ├── navigation/   # constantes de routes
    │   ├── localization/ # LocaleKeys généré (ne pas modifier)
    │   ├── observability/# rapports d'erreurs, analytique, nettoyage des données
    │   └── di/           # l'instance getIt
    ├── ui_kit/           # jetons Material 3, points de rupture, AdaptiveScaffold, composants
    ├── animals/ · …      # paquets de fonctionnalité : data / domain / presentation
    ├── app_services/     # services qui relient les fonctionnalités : session, stockage, registres DI
    └── shell/            # écrans qui composent les fonctionnalités, arbre du routeur
```

---

## Localisation

La localisation utilise **easy_localization**. Les traductions se trouvent dans `assets/translations/en.json` et `assets/translations/ru.json`, et les clés sont générées dans `LocaleKeys` (`modules/base/localization/lib/src/locale_keys.g.dart`). L'anglais et le russe sont tous deux complets ; la locale de repli est `ru`.

**Aucune chaîne de caractères visible par l'utilisateur ne doit être codée en dur** dans l'UI.

Pour ajouter une chaîne :

1. Ajoutez la **même clé** à la fois dans `assets/translations/en.json` **et** dans `assets/translations/ru.json`.
2. Régénérez les clés :

   ```bash
   fvm dart run melos run l10n
   ```

3. Utilisez-la dans le code :

   ```dart
   Text(LocaleKeys.someKey.tr())
   ```

---

## Tests

- **Les tests unitaires et BLoC/Cubit** se trouvent dans `test/unit/` et utilisent `mocktail` + `bloc_test` :

  ```bash
  fvm flutter test
  ```

  Exécutez un seul fichier ou filtrez par nom :

  ```bash
  fvm flutter test test/unit/path/to/foo_test.dart
  fvm flutter test --name "description substring"
  ```

- **Les tests de bout en bout** utilisent **Patrol** (`integration_test/`, configuré dans le bloc `patrol:` de `pubspec.yaml`) :

  ```bash
  patrol test --flavor dev
  ```

  Contre le serveur mock local, sans backend (démarre Mockoon, pointe le build dev dessus et lance tous les scénarios sur l'émulateur Android démarré ; le workflow hebdomadaire **E2E** exécute le même script) :

  ```bash
  tool/ci/e2e_mock.sh
  ```

  Les mêmes scénarios sur un simulateur iOS, où le serveur mock est `localhost` :

  ```bash
  MOCK_HOST=localhost tool/ci/e2e_mock.sh -d <simulator id>
  ```

Les nouvelles fonctionnalités doivent être accompagnées de tests. Les corrections de bugs devraient inclure un test de non-régression lorsque cela est pertinent.

---

## Liste de vérification avant PR

Avant d'ouvrir une pull request, vérifiez chacun des points suivants :

- [ ] Le code est formaté : `fvm dart format -l 120 lib test`.
- [ ] L'analyse statique est propre : `fvm flutter analyze`.
- [ ] Tous les tests passent : `fvm flutter test`.
- [ ] Le code généré est régénéré si une annotation `@injectable` / `@JsonSerializable` a été modifiée : `fvm dart run build_runner build --delete-conflicting-outputs` ; si la spécification OpenAPI a changé, `melos genapi`.
- [ ] Les nouvelles clés de localisation ont été ajoutées à **la fois** dans `en.json` et `ru.json`, et `LocaleKeys` a été régénéré.
- [ ] Aucune chaîne de caractères visible par l'utilisateur codée en dur ne subsiste dans l'UI.
- [ ] Les commits respectent les Conventional Commits.
- [ ] La branche est basée sur `develop`.

Committez tout fichier régénéré — les fichiers générés commités dans le dépôt font foi pour l'analyseur.

---

## Ouvrir une pull request

1. Poussez votre branche de fonctionnalité vers votre fork :

   ```bash
   git push -u origin feature/short-descriptive-name
   ```

2. Ouvrez une pull request **contre `develop`** sur le dépôt upstream.

3. Renseignez la description de la PR : ce qui a changé, pourquoi, et comment cela a été testé. **Liez l'issue associée** (par exemple `Closes #123`) afin qu'elle soit suivie et fermée automatiquement à la fusion.

4. Assurez-vous que **la CI est au vert.** Le workflow `.github/workflows/ci.yml` exécute l'analyse + les tests, une build APK Android dev, et une build iOS non signée.

5. Répondez aux retours de revue en poussant des commits supplémentaires sur la même branche.

Gardez les PR ciblées et raisonnablement petites — les PR plus petites sont revues et fusionnées plus rapidement.

---

## Signaler des bugs

Merci d'ouvrir une issue sur GitHub en utilisant les **modèles d'issue** fournis. Un bon rapport de bug comprend :

- Un titre clair et descriptif.
- Les étapes de reproduction.
- Le comportement attendu par rapport au comportement observé.
- La variante (`dev` / `prod`), l'appareil et la version de l'OS.
- Des logs, captures d'écran ou un enregistrement d'écran le cas échéant.

Recherchez d'abord dans les issues existantes pour éviter les doublons. Pour les rapports sensibles en matière de sécurité, contactez les mainteneurs en privé plutôt que d'ouvrir une issue publique.

---

Merci de contribuer à l'amélioration d'acits_flutter et de soutenir les refuges pour animaux.
