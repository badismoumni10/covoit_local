# 🚗 CoVoiturage Local

Application mobile de covoiturage développée avec Flutter et Firebase.

## 📌 Présentation du projet

CoVoiturage Local est une application qui met en relation
les conducteurs et les passagers afin de faciliter les déplacements,
partager les frais de transport et encourager la mobilité durable.

## 🎯 Objectifs

- Faciliter la recherche de trajets.
- Réduire les frais de transport.
- Simplifier la publication et la réservation des trajets.
- Encourager le covoiturage.

## 📱 Fonctionnalités principales

### Passager

- Inscription et connexion.
- Recherche et filtrage des trajets.
- Réservation et annulation.
- Calcul automatique du montant de la réservation.
- Choix du mode de paiement.
- Évaluation du conducteur.

### Conducteur

- Publication de nouveaux trajets.
- Modification et suppression des trajets.
- Gestion des places disponibles.
- Clôture des trajets.
- Évaluation des passagers.

### Fonctionnalités complémentaires

- Messagerie.
- Notifications.
- Carte interactive.
- Gestion du profil utilisateur.
- Interface d'administration.
- Calculateur écologique.

## 🛠️ Technologies utilisées

| Technologie | Utilisation |
|---|---|
| Flutter | Développement de l'application mobile |
| Dart | Langage de programmation |
| Firebase Authentication | Authentification des utilisateurs |
| Cloud Firestore | Stockage des données |
| OpenStreetMap | Cartographie |
| BLoC | Gestion des états |
| Figma | Conception des interfaces |
| VS Code | Environnement de développement |
| Git et GitHub | Gestion des versions |

## 🏗️ Architecture du projet

Le module des trajets utilise une Clean Architecture
organisée en trois couches : présentation, domaine et données.

```text
lib/
├── data/
│   └── repositories/
├── domain/
│   ├── entities/
│   ├── repositories/
│   └── usecases/
├── presentation/
│   └── bloc/
├── screens/
└── main.dart
```

Cette architecture facilite la maintenance, les tests
et l'évolution de l'application.

## ⚙️ Installation et exécution

### Prérequis

- Flutter SDK
- Android SDK
- Visual Studio Code ou Android Studio
- Un émulateur Android ou un appareil physique
- Un projet Firebase configuré

### Cloner le projet

```bash
git clone https://github.com/badismoumni10/covoit_local.git
cd covoit_local
```

### Installer les dépendances

```bash
flutter pub get
```

### Configurer Firebase

Configurer Firebase Authentication et Cloud Firestore,
avec les règles de sécurité adaptées au projet.

Ajouter une configuration Firebase Android autorisée
dans android/app/google-services.json.

Ce fichier de configuration locale est exclu du dépôt Git.

### Lancer l'application

```bash
flutter run
```

## 🧪 Tests fonctionnels

Les principaux scénarios testés sont :

- Connexion et inscription.
- Publication et recherche de trajets.
- Réservation et annulation.
- Mise à jour des places disponibles.
- Modification et suppression des trajets.
- Clôture d'un trajet.

## 🚀 Perspectives d'amélioration

- Intégration d'un système de paiement réel.
- Amélioration des tests automatisés.
- Extension de la Clean Architecture aux autres modules.
- Optimisation des performances.

## ℹ️ Remarque

Le paiement en ligne est actuellement simulé.
Aucune transaction bancaire réelle n'est effectuée.

## 👨‍💻 Auteur

**Badis Moumni**

Projet académique de développement mobile.

Année universitaire : 2026-2027.