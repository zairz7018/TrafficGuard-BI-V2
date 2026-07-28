# TrafficGuard

Plateforme mobile de surveillance du trafic et de gestion de la sécurité routière, basée sur l'IA, destinée aux autorités algériennes. Application Flutter consommant une API backend FastAPI.

## Stack technique

- **Flutter** (Dart >=3.3.0) avec **Riverpod 2.x** (`flutter_riverpod`, `riverpod_annotation`, `riverpod_generator`) pour la gestion d'état
- **go_router** pour le routage et la protection des routes (redirections selon l'authentification/le rôle)
- **Dio** + `AuthInterceptor` pour les appels réseau avec rafraîchissement automatique du token JWT
- **flutter_secure_storage** pour le stockage sécurisé des tokens
- **google_maps_flutter** pour la cartographie (centre par défaut : Alger, 36.7372, 3.0868)
- **fl_chart** pour les graphiques du tableau de bord
- **freezed** + **json_serializable** pour les modèles immuables et la sérialisation JSON
- Police **Cairo**, support de l'arabe (RTL) et du français (langue principale)

## Backend

L'API est servie en local sur `http://127.0.0.1:8000/api` (FastAPI). Voir `lib/core/constants/api_constants.dart` pour les endpoints.

## Rôles utilisateurs

- **admin** : accès complet
- **agent** : accès limité (terrain)
- **decision_maker** : accès aux analyses et tableaux de bord uniquement

## Fonctionnalités

| Module | Description |
|---|---|
| **Auth** | Connexion, écran de démarrage (splash), gestion JWT |
| **Dashboard** | Indicateurs clés (KPI) et graphiques (fl_chart), tableau Superset |
| **Infractions** | Liste et détail des infractions routières |
| **Vehicles** | Liste, détail et historique des véhicules |
| **Alerts** | Liste, détail et accusé de réception des alertes |
| **Black Spots** | Liste, détail, carte et création/édition des points noirs (zones à risque) |
| **Upload Video** | Téléversement de vidéos avec suivi de progression et résultats de détection |
| **Profile / Settings** | Profil utilisateur, thème, changement de langue |

## Architecture du projet

```
lib/
├── core/              # Réseau (Dio, intercepteurs), stockage, thème, constantes, utilitaires
├── shared/            # Widgets, modèles et extensions réutilisables
├── features/          # Un dossier par fonctionnalité (data / domain / presentation)
│   ├── auth/
│   ├── dashboard/
│   ├── infractions/
│   ├── vehicles/
│   ├── alerts/
│   ├── black_spots/
│   ├── upload_video/
│   └── profile/
├── routes/            # Configuration go_router
└── main.dart
```

Chaque module de `features/` suit une architecture en couches :
- `data/` : modèles (freezed/json_serializable) et services d'appel API
- `domain/` : providers Riverpod (logique métier et état)
- `presentation/` : écrans et widgets

## Démarrage

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

> Le backend FastAPI doit être lancé sur `127.0.0.1:8000` pour que l'application fonctionne pleinement.
