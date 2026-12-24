# 📸 SnapQuest : jeux de reconnaissance d'images

**Projet du module Système Mobile (M2 IV, USTHB, 2026/2027)**
Flutter + Firebase + serveur Backend Python + modèle d'Intelligence Artificielle pré-entraîné

---

## Sommaire

1. [Le but du projet (expliqué simplement)](#1-le-but-du-projet-expliqué-simplement)
2. [Les notions à connaître (de zéro)](#2-les-notions-à-connaître-de-zéro)
3. [L'architecture : les 3 parties](#3-larchitecture--les-3-parties)
4. [Le pipeline : ce qui se passe pendant une partie](#4-le-pipeline--ce-qui-se-passe-pendant-une-partie)
5. [Ce qu'on a réalisé (exigences de l'énoncé → solution)](#5-ce-quon-a-réalisé-exigences-de-lénoncé--solution)
6. [Le lien avec les TP](#6-le-lien-avec-les-tp)
7. [Les packages Flutter choisis (Flutter Gems)](#7-les-packages-flutter-choisis-flutter-gems)
8. [Organisation des fichiers](#8-organisation-des-fichiers)
9. [Le serveur Backend en détail](#9-le-serveur-backend-en-détail)
10. [L'intelligence artificielle en détail](#10-lintelligence-artificielle-en-détail)
11. [Firebase en détail](#11-firebase-en-détail)
12. [Installation et lancement, pas à pas](#12-installation-et-lancement-pas-à-pas)
13. [Scénario de démonstration (pour la présentation)](#13-scénario-de-démonstration-pour-la-présentation)
14. [Dépannage](#14-dépannage)
15. [Pistes d'amélioration](#15-pistes-damélioration)
16. [Glossaire](#16-glossaire)

---

## 1. Le but du projet (expliqué simplement)

Le prof demande une **application mobile de jeux** : l'application te donne une **mission**,
par exemple *« Trouve une rose »*, avec le nom et une photo de la rose.
Tu cherches une rose autour de toi, tu la **prends en photo avec la caméra du téléphone**,
et une **intelligence artificielle** vérifie si c'est bien une rose.

- ✅ Si c'est bon : un **son de victoire**, des **points** gagnés, des confettis.
- ❌ Sinon : un **son d'erreur**, l'appli t'explique ce que l'IA a vu, et tu **réessaies**.

Notre application s'appelle **SnapQuest** et propose **3 jeux** (l'énoncé en demande au moins 2) :

| Jeu | Ce qu'il faut trouver | Points |
|---|---|---|
| 🌸 **Chasse aux plantes** | rose, tournesol, marguerite, tulipe, pissenlit, lavande, cactus, aloe vera, orchidée, coquelicot | 10 |
| 🪑 **Chasse aux objets** | chaise, tasse, bouteille, ordinateur portable, téléphone, livre, clavier, ciseaux, chaussure, sac à dos, lunettes, horloge | 15 |
| 🚦 **Code de la route** | stop, cédez le passage, sens interdit, limitation de vitesse, passage piétons, feu tricolore, rond-point, stationnement interdit | 20 |

En plus, l'énoncé demande :
- un **compte utilisateur** (inscription, connexion, mot de passe oublié, connexion automatique) ;
- un **écran d'accueil** avec le nom complet, le total de points et le **classement** du joueur ;
- un **historique** des parties et un **classement général** qui se met à jour tout seul ;
- la gestion des **permissions** (caméra) et des **notifications** ;
- une architecture **obligatoire en 3 parties** : appli Flutter / serveur Backend / modèle d'IA.

Bonus réalisés (proposés par l'énoncé) : **défi chronométré**, **badges**, **statistiques personnelles**,
**séries de victoires**, **rappel quotidien**, choix d'une photo depuis la **galerie**.

---

## 2. Les notions à connaître (de zéro)

| Notion | Explication simple |
|---|---|
| **Flutter** | Outil de Google pour créer des applications mobiles (Android, iOS) avec un seul code. |
| **Dart** | Le langage de programmation utilisé par Flutter. |
| **Widget** | En Flutter, *tout* est un widget : un texte, un bouton, une page, une liste... On les imbrique comme des briques. |
| **StatelessWidget / StatefulWidget** | Un widget *stateless* ne change pas. Un widget *stateful* a un **état** (`State`) qui peut changer ; on appelle `setState()` pour redessiner l'écran. |
| **Future / async / await** | Une opération qui prend du temps (réseau, caméra...). `await` attend le résultat sans bloquer l'appli (vu au TP5). |
| **Stream** | Un « flux » de valeurs dans le temps. Firestore envoie une nouvelle valeur à chaque changement → l'écran se met à jour **automatiquement**. |
| **Package** | Une bibliothèque toute faite qu'on ajoute avec `flutter pub add nom` (ex. `camera`, `just_audio`). Le site **Flutter Gems** les classe par catégorie. |
| **Firebase** | Services en ligne de Google. On utilise **Firebase Authentication** (comptes) et **Cloud Firestore** (base de données). |
| **Firestore** | Base de données NoSQL : des **collections** qui contiennent des **documents** (comme des fiches JSON). |
| **Backend (serveur)** | Un programme qui tourne sur un ordinateur et répond aux demandes de l'appli. Ici en **Python** avec **FastAPI**. |
| **API REST** | Les « adresses » que le serveur propose, ex. `GET /api/games` = « donne-moi la liste des jeux ». |
| **HTTP / JSON** | HTTP = le protocole du web (requêtes GET, POST). JSON = format texte pour échanger des données : `{"points": 10}`. |
| **Base64** | Une façon d'écrire une image (des octets) sous forme de texte pour la mettre dans du JSON. |
| **IA / modèle pré-entraîné** | Un programme qui a déjà « appris » sur des millions d'images. On l'utilise directement, **sans l'entraîner** (l'énoncé l'interdit d'ailleurs). |
| **Classification d'image** | Donner une image au modèle → il répond « c'est une rose à 92 % ». |
| **Permission** | Android demande l'accord de l'utilisateur pour la caméra, les notifications... |
| **Token (jeton)** | Une « carte d'identité numérique » fournie par Firebase après connexion ; l'appli l'envoie au serveur pour prouver qui joue. |

---

## 3. L'architecture : les 3 parties

```
┌──────────────────────────┐   HTTP + JSON (photo en base64)  ┌──────────────────────────┐
│   📱 APPLICATION FLUTTER │ ───────────────────────────────▶ │  🖥️ SERVEUR BACKEND       │
│                          │ ◀─────────────────────────────── │  Python + FastAPI         │
│ • écrans, navigation     │      résultat : correct ?        │                           │
│ • caméra, permissions    │      prédictions, points         │ • logique des jeux        │
│ • sons, notifications    │                                  │ • calcul des points       │
│ • affichage des résultats│                                  │ • badges                  │
└────────────┬─────────────┘                                  │ ┌───────────────────────┐ │
             │                                                │ │ 🧠 MODÈLE IA (CLIP)    │ │
             │ connexion / inscription                        │ │ pré-entraîné, exécuté │ │
             │ lecture en temps réel                          │ │ SUR LE SERVEUR        │ │
             │ (points, classement, historique)               │ └───────────────────────┘ │
             ▼                                                └────────────┬──────────────┘
┌──────────────────────────────────────────────────────────┐               │
│ 🔥 FIREBASE                                                │ ◀────────────┘
│ • Authentication : comptes (email + mot de passe)          │  écrit les scores,
│ • Firestore : profils, points, badges, historique          │  l'historique et les badges
└──────────────────────────────────────────────────────────┘  (SDK Firebase Admin)
```

**Qui fait quoi ?**

1. **Application Flutter** (`mobile/`) : tout ce que l'utilisateur voit et touche. Elle ne
   contient **pas** l'IA (exigence de l'énoncé : le modèle ne doit pas tourner dans Flutter).
2. **Serveur Backend** (`backend/`) : reçoit les photos, demande à l'IA ce qu'elle voit, décide si
   c'est la bonne réponse, calcule les points et les **enregistre dans Firebase**.
3. **Modèle d'IA** (dans le serveur) : **CLIP** d'OpenAI, pré-entraîné, chargé par le serveur.

**Pourquoi c'est le serveur qui écrit les points (et pas l'appli) ?** Pour **empêcher la triche** :
si l'appli pouvait écrire ses points elle-même, un petit malin pourrait s'en donner 10 000. Les règles
de sécurité Firestore interdisent donc à l'appli de modifier les points ; seul le serveur le peut.

---

## 4. Le pipeline : ce qui se passe pendant une partie

```mermaid
sequenceDiagram
    actor J as Joueur
    participant A as App Flutter
    participant S as Serveur (FastAPI)
    participant IA as Modèle CLIP
    participant F as Firebase

    J->>A: choisit « Chasse aux plantes »
    A->>S: POST /api/games/plants/start (+ jeton Firebase)
    S-->>A: cible tirée au hasard : « Rose » + image
    A->>J: affiche la mission (nom + image)
    J->>A: prend une photo (caméra)
    A->>S: POST /api/sessions/{id}/answer {image: base64}
    S->>IA: image + liste des classes du jeu
    IA-->>S: probabilités : rose 91 %, tulipe 5 %...
    S-->>A: correct = true, prédictions, message
    A->>J: 🔊 son de victoire + confettis (ou son d'erreur + réessayer)
    A->>S: POST /api/sessions/{id}/finish
    S->>F: enregistre score, historique, badges (transaction)
    S-->>A: score, total, nouveaux badges
    A->>J: 🔔 notification « +10 points »
    F-->>A: le classement et l'accueil se mettent à jour tout seuls (Stream)
```

**Étape par étape :**

1. **Connexion.** L'appli vérifie avec Firebase si l'utilisateur est déjà connecté. Si oui → accueil
   directement. Sinon → écran de connexion.
2. **Choix du jeu.** L'écran *Jeux* demande au serveur la liste des jeux (`GET /api/games`).
   Le joueur choisit un jeu puis un mode : *classique* ou *défi chronométré*.
3. **Début de partie.** Le serveur tire une cible au hasard et crée une « session » (partie en cours)
   qu'il garde en mémoire : nombre d'essais, heure de début, cible... L'appli affiche le nom et
   l'image de la cible.
4. **Permission caméra.** Avant d'ouvrir la caméra, l'appli demande la permission (`permission_handler`).
   Si elle est refusée définitivement, on propose d'ouvrir les paramètres du téléphone.
5. **Photo.** L'écran caméra (repris du TP4) prend la photo et renvoie son chemin.
6. **Envoi.** L'appli lit le fichier, l'encode en **base64** et l'envoie en **JSON** au serveur.
7. **Classification.** Le serveur donne l'image à **CLIP** avec la liste des cibles du jeu
   (+ des « distracteurs » comme *mur, personne, sol*). CLIP renvoie une probabilité par classe.
8. **Validation.** La réponse est **correcte** si la classe la plus probable est la cible **et** que
   la confiance dépasse **30 %**. Sinon, le serveur renvoie ce que l'IA a vu (top 3).
9. **Retour au joueur.** Bonne réponse → `just_audio` joue `success.wav`, confettis. Mauvaise réponse
   → `error.wav`, explication, nouvelle tentative (5 maximum, symbolisées par des cœurs ❤️).
10. **Fin de partie.** L'appli appelle `/finish`. Le serveur **calcule le score**, met à jour le profil
    (points, stats, série, badges) et ajoute une ligne dans l'historique, le tout dans une
    **transaction Firestore**.
11. **Mise à jour automatique.** L'accueil, le classement et l'historique écoutent Firestore avec des
    **Streams** : ils se redessinent tout seuls dès que le serveur a écrit. Une **notification** annonce
    les points gagnés et les nouveaux badges.

### Calcul des points

| Situation | Points |
|---|---|
| Trouvé à la 1re tentative | 100 % des points du jeu |
| Chaque tentative supplémentaire | −20 % (minimum 20 %) |
| Défi chronométré réussi dans le temps | × 1,5 |
| Perdu / abandon / temps écoulé | 0 |

Exemple : *Chasse aux objets* (15 pts) trouvée au 2e essai en mode chronométré → 15 × 0,8 × 1,5 = **18 pts**.

---

## 5. Ce qu'on a réalisé (exigences de l'énoncé → solution)

| Exigence de l'énoncé | Notre solution | Fichier(s) |
|---|---|---|
| Authentification Firebase : créer un compte | Formulaire prénom, nom, email, mot de passe | `mobile/lib/screens/auth/register_screen.dart` |
| Se connecter | Email + mot de passe | `screens/auth/login_screen.dart` |
| Mot de passe oublié | Email de réinitialisation envoyé par Firebase | `screens/auth/forgot_password_screen.dart` |
| Enregistrer nom, prénom, email | Document `users/{uid}` dans Firestore | `services/auth_service.dart` |
| Déjà connecté → accès direct | `authStateChanges()` dans `AuthGate` | `screens/auth_gate.dart` |
| Accueil : bienvenue + nom complet + points + classement | Carte dégradée avec points et rang `#2 sur 15` | `screens/home_screen.dart` |
| 2e interface : accès aux jeux | Liste des jeux récupérée depuis le serveur | `screens/games_screen.dart` |
| Au moins 2 jeux de reconnaissance d'images | **3 jeux** : plantes, objets, panneaux | `backend/app/games.py` |
| Afficher le nom et l'image de la cible | Image servie par le serveur (`/static/targets/`) | `screens/game_screen.dart` |
| Photo avec la caméra | Écran caméra (TP4 amélioré) | `screens/camera_screen.dart` |
| Image envoyée au serveur, classée par un modèle pré-entraîné | JSON + base64 → CLIP | `services/api_service.dart`, `backend/app/classifier.py` |
| Son de réussite / son d'erreur | `just_audio` (TP3) | `services/sound_service.dart`, `assets/sounds/` |
| Points attribués, nouvelle tentative si erreur | Calcul côté serveur, 5 essais | `backend/app/sessions.py` |
| Permissions (caméra) | `permission_handler` + dialogue vers les paramètres | `services/permission_service.dart` |
| Notifications | `flutter_local_notifications` : résultat, badge, rappel quotidien | `services/notification_service.dart` |
| Communication HTTP + JSON | Package `http` | `services/api_service.dart` |
| Backend Node.js ou **Python** | **Python + FastAPI** | `backend/app/main.py` |
| API : récupérer les jeux | `GET /api/games` | `main.py` |
| API : soumettre une image pour classification | `POST /api/classify` | `main.py` |
| API : valider une réponse | `POST /api/sessions/{id}/answer` | `main.py` |
| API : enregistrer les résultats d'une partie | `POST /api/sessions/{id}/finish` | `main.py` |
| Modèle accessible via le serveur, pas dans Flutter | CLIP chargé par le serveur uniquement | `classifier.py` |
| Scores sauvegardés dans Firebase | Firestore via SDK Admin (transaction) | `backend/app/store.py` |
| Historique : jeu, date, tentatives, score | Collection `users/{uid}/history` | `screens/history_screen.dart` |
| Classement général actualisé automatiquement | Stream Firestore trié par points, podium | `screens/leaderboard_screen.dart` |
| *Bonus* défis chronométrés | Mode chrono avec compte à rebours, points × 1,5 | `game_screen.dart`, `sessions.py` |
| *Bonus* badges / récompenses | 11 badges calculés par le serveur | `backend/app/badges.py`, `profile_screen.dart` |
| *Bonus* statistiques personnelles | Parties, victoires, taux, meilleure série, stats par jeu | `profile_screen.dart` |
| Identité visuelle | Nom, logo, couleurs indigo/ambre, police Poppins, Material 3 | `lib/theme.dart`, `widgets/common.dart` |

---

## 6. Le lien avec les TP

Le projet réutilise directement ce qu'on a vu en TP, avec des améliorations :

| TP | Ce qu'on a appris | Où on le retrouve dans le projet | Amélioration |
|---|---|---|---|
| **TP1** | Créer un projet Flutter, lancer sur émulateur / téléphone, générer un APK | Toute l'application | — |
| **TP2** | Afficher une image (`Image.asset`), déclarer des assets dans `pubspec.yaml`, naviguer entre 2 écrans (`Navigator.push`) | Sons déclarés dans les assets ; navigation entre tous les écrans ; images des cibles | `Image.network` (images venant du serveur), barre de navigation à 5 onglets |
| **TP3** | Lire un son avec `just_audio` | `services/sound_service.dart` : son de réussite / d'erreur | Sons générés pour le projet |
| **TP4** | Caméra : `availableCameras()`, `CameraController`, `CameraPreview`, `takePicture()`, afficher la photo avec `Image.file` | `screens/camera_screen.dart` | Caméra arrière, flash, cadre de visée, nom de la cible affiché, libération de la caméra en arrière-plan, gestion des permissions |
| **TP5** | Threads en Dart : `Future`, `async/await`, `Future.delayed` ; enregistrer la photo dans le système de fichiers | Tous les appels réseau sont des `Future` ; le chronomètre utilise un `Timer.periodic` ; la photo est enregistrée dans un fichier puis lue pour l'envoi | Le serveur charge aussi le modèle IA dans un **thread** à part pour démarrer vite |
| **TP6** | Profilage mémoire / CPU / énergie | On libère la caméra (`dispose`) quand on quitte l'écran ou que l'appli passe en arrière-plan, on réduit la taille des photos (`ResolutionPreset.medium`, `maxWidth: 1024`) | Moins de mémoire et de données envoyées |

---

## 7. Les packages Flutter choisis (Flutter Gems)

Le prof nous a conseillé **[Flutter Gems](https://fluttergems.dev/)**, un catalogue des meilleurs packages
classés par catégorie. On a choisi des packages **populaires, maintenus et simples** :

| Catégorie Flutter Gems | Package | Rôle dans le projet |
|---|---|---|
| Firebase | `firebase_core` | Initialiser Firebase |
| Firebase / Authentication | `firebase_auth` | Comptes : inscription, connexion, mot de passe oublié |
| Firebase / Database | `cloud_firestore` | Lire profils, classement, historique en temps réel |
| Camera | `camera` | Prendre la photo (TP4) |
| Audio | `just_audio` | Jouer les sons (TP3) |
| Permissions | `permission_handler` | Demander caméra et notifications |
| Notifications | `flutter_local_notifications` | Notifications locales + rappel quotidien |
| Image Picker | `image_picker` | Choisir une photo dans la galerie (pratique sur émulateur) |
| Networking / HTTP | `http` | Requêtes vers le serveur |
| State Management | `provider` | Partager les services entre écrans (solution recommandée par Flutter) |
| Storage | `shared_preferences` | Mémoriser l'adresse du serveur et les réglages |
| Date & Time | `intl` | Formater les dates de l'historique |
| Fonts | `google_fonts` | Police Poppins (identité visuelle) |
| Animation | `confetti` | Confettis lors d'une victoire |

Côté serveur (Python) : `fastapi` (API web), `uvicorn` (lance le serveur), `firebase-admin` (accès à
Firebase), `transformers` + `torch` (modèle CLIP), `pillow` (lecture des images).

---

## 8. Organisation des fichiers

```
projet/
├── README.md                     ← ce fichier
├── firebase/
│   └── firestore.rules           ← règles de sécurité de la base de données
├── backend/                      ← SERVEUR PYTHON
│   ├── requirements.txt          ← bibliothèques Python à installer
│   ├── app/
│   │   ├── main.py               ← les API (routes) du serveur
│   │   ├── games.py              ← catalogue des 3 jeux et de leurs cibles
│   │   ├── classifier.py         ← le modèle d'IA CLIP
│   │   ├── sessions.py           ← parties en cours + calcul des points
│   │   ├── badges.py             ← règles d'obtention des badges
│   │   ├── store.py              ← écriture/lecture dans Firestore
│   │   └── auth.py               ← vérification du jeton Firebase
│   ├── static/targets/           ← images de référence des 30 cibles
│   ├── scripts/download_images.py← (re)télécharge ces images depuis Wikipédia
│   └── tests/test_api.py         ← tests automatiques du serveur
└── mobile/                       ← APPLICATION FLUTTER
    ├── pubspec.yaml              ← dépendances (packages) et assets
    ├── assets/sounds/            ← success.wav, error.wav
    ├── android/app/src/main/AndroidManifest.xml  ← permissions Android
    ├── tool/patch_android.py     ← règle minSdk + desugaring automatiquement
    ├── test/widget_test.dart     ← tests unitaires
    └── lib/
        ├── main.dart             ← point d'entrée : Firebase, notifications, Provider
        ├── theme.dart            ← couleurs, police, style des composants
        ├── firebase_options.dart ← généré par « flutterfire configure »
        ├── models/               ← classes de données (Game, AppUser, HistoryEntry...)
        ├── services/             ← logique : API, auth, Firestore, sons, notifications, permissions
        ├── widgets/common.dart   ← composants réutilisables (cartes, logo, stats...)
        └── screens/              ← les écrans
            ├── auth_gate.dart        (connecté ou pas ?)
            ├── auth/                 (connexion, inscription, mot de passe oublié)
            ├── main_shell.dart       (barre de navigation 5 onglets)
            ├── home_screen.dart      (accueil)
            ├── games_screen.dart     (liste des jeux)
            ├── game_screen.dart      (une partie)
            ├── camera_screen.dart    (prise de photo)
            ├── leaderboard_screen.dart (classement)
            ├── history_screen.dart   (historique)
            ├── profile_screen.dart   (stats + badges)
            └── settings_screen.dart  (adresse du serveur, rappels)
```

**Principe d'organisation (qualité du code)** : les *écrans* (`screens/`) ne font que de l'affichage ;
toute la logique (réseau, Firebase, sons...) est dans des *services* (`services/`), et les données
sont décrites par des *modèles* (`models/`). Chaque fichier a une seule responsabilité.

---

## 9. Le serveur Backend en détail

### Les API

Toutes les réponses sont en JSON. Les routes marquées 🔒 exigent l'en-tête
`Authorization: Bearer <jeton Firebase>`.

| Méthode | Adresse | Rôle |
|---|---|---|
| GET | `/api/health` | État du serveur (IA prête ? Firebase activé ?) |
| GET | `/api/games` | **Liste des jeux disponibles** (avec leurs cibles) |
| GET | `/api/games/{id}` | Détail d'un jeu |
| GET | `/api/badges` | Catalogue des badges |
| POST 🔒 | `/api/classify` | **Soumettre une image pour classification** (sans jouer) |
| POST 🔒 | `/api/games/{id}/start` | Démarrer une partie : cible tirée au hasard |
| POST 🔒 | `/api/sessions/{id}/answer` | **Valider une réponse** (photo → IA → correct ?) |
| POST 🔒 | `/api/sessions/{id}/finish` | **Enregistrer le résultat** de la partie dans Firebase |
| GET | `/api/leaderboard` | Classement général |
| GET 🔒 | `/api/me/history` | Historique du joueur |

👉 Quand le serveur tourne, ouvrez **http://localhost:8000/docs** : FastAPI génère une page
interactive pour tester chaque API (très pratique pour la présentation).

Exemple de réponse à `POST /api/sessions/{id}/answer` :

```json
{
  "correct": false,
  "game_over": false,
  "attempts": 1,
  "attempts_left": 4,
  "predictions": [
    {"label": "cup", "name": "Tasse", "confidence": 0.62},
    {"label": "bottle", "name": "Bouteille", "confidence": 0.21},
    {"label": "other", "name": "Autre (table)", "confidence": 0.08}
  ],
  "message": "Raté : l'IA voit plutôt « Tasse » (62 %)."
}
```

### Sécurité et anti-triche

- Le serveur vérifie le **jeton Firebase** de chaque requête (`auth.py`) : impossible de jouer au nom d'un autre.
- La **cible, le nombre d'essais et le chrono** sont gardés **sur le serveur** : l'appli ne peut pas mentir.
- Les **points sont calculés et écrits par le serveur** ; les règles Firestore interdisent à l'appli de les modifier.
- Une partie ne peut être enregistrée **qu'une seule fois**.

### Badges

| Badge | Condition |
|---|---|
| Premier pas | Gagner sa première partie |
| Œil de lynx | Trouver du premier coup |
| Éclair | Trouver en moins de 15 s |
| Contre la montre | Gagner un défi chronométré |
| En série | 3 victoires d'affilée |
| Botaniste / Détective / As du volant | 5 plantes / objets / panneaux trouvés |
| Explorateur | Gagner au moins une fois à chaque jeu |
| Centurion / Légende | 100 / 500 points |

---

## 10. L'intelligence artificielle en détail

### Le modèle : CLIP (`openai/clip-vit-base-patch32`)

CLIP est un modèle **pré-entraîné** par OpenAI sur 400 millions de couples *(image, texte)* trouvés
sur Internet. Il a appris à dire **à quel point une image correspond à une phrase**.
On le télécharge automatiquement depuis Hugging Face au premier lancement (~600 Mo). **On ne
l'entraîne pas** : on l'utilise tel quel, comme demandé.

### La classification « zero-shot »

« Zero-shot » = classer des images dans des catégories **sans aucun entraînement spécifique**.
Pour chaque jeu, on écrit une phrase par classe :

```
"a photo of a rose flower"        → Rose
"a photo of a sunflower"          → Tournesol
...
"a photo of a wall"               → (distracteur)
"a photo of a person"             → (distracteur)
```

CLIP compare la photo à chaque phrase et donne un score ; une fonction **softmax** transforme ces
scores en **probabilités** (total = 100 %). La classe la plus probable est la prédiction.

**Pourquoi des « distracteurs » ?** Si on ne donnait que les 10 fleurs, une photo de mur serait
quand même classée dans une fleur (la « moins pire »). Avec *mur, sol, personne...*, une photo
sans rapport tombe dans « Autre » et le joueur n'est pas validé par erreur.

**Pourquoi CLIP plutôt qu'un modèle ImageNet classique ?**
- Un **seul modèle** pour les 3 jeux (plantes, objets **et** panneaux) ;
- Les classes sont **définies par du texte** : ajouter une cible = ajouter une ligne dans `games.py` ;
- Les images de test appartiennent forcément aux classes prises en charge, puisque c'est nous qui les définissons.

**Vérification** : on a testé le modèle sur les 30 images de référence → **30/30 reconnues**
(temps d'analyse ≈ 1 seconde par photo sur un PC portable, sans carte graphique).

### Le mode « mock » (tests)

`AI_MODE=mock` remplace CLIP par un faux classifieur aléatoire : utile pour tester l'appli rapidement
sans télécharger le modèle. **Ne pas l'utiliser pour la démo.**

---

## 11. Firebase en détail

### Structure des données (Firestore)

```
users (collection)
 └── {uid}  (un document par joueur)
      ├── firstName, lastName, email, createdAt   ← écrits par l'appli à l'inscription
      ├── totalPoints, gamesPlayed, gamesWon       ← écrits par le serveur
      ├── currentStreak, bestStreak, badges[]
      ├── stats: { plants: {played, won, points}, objects: {...}, signs: {...} }
      └── history (sous-collection)
           └── {partieId}: gameId, gameName, targetId, targetName,
                           attempts, score, won, timed, duration, date
```

### Règles de sécurité (`firebase/firestore.rules`)

- Un utilisateur connecté peut **lire** tous les profils (nécessaire pour le classement).
- Il peut **créer** son profil avec 0 point, et modifier **seulement** son nom/prénom.
- Il ne peut **jamais** écrire ses points, badges ou historique : seul le serveur le fait
  (le SDK Admin du serveur n'est pas soumis aux règles).

---

## 12. Installation et lancement, pas à pas

### 12.0 Prérequis

- **Flutter** + **Android Studio** installés (voir le PDF *Installation et configuration flutter*) → `flutter doctor` doit être vert pour Android.
- **Python 3.10 ou plus** → `python --version`
- **Node.js** (pour installer l'outil Firebase) → `node --version`
- Un compte Google (pour Firebase).

### 12.1 Créer le projet Firebase (une seule fois)

1. Aller sur **https://console.firebase.google.com** → *Ajouter un projet* (ex. `snapquest`). Google Analytics : facultatif.
2. Menu **Authentication** → *Commencer* → onglet *Sign-in method* → activer **Adresse e-mail/Mot de passe**.
3. Menu **Firestore Database** → *Créer une base de données* → choisir une région proche (ex. `europe-west`) → mode **production**.
4. Onglet **Règles** de Firestore → coller le contenu de `firebase/firestore.rules` → *Publier*.
5. **Clé du serveur** : ⚙️ *Paramètres du projet* → *Comptes de service* → *Générer une nouvelle clé privée*.
   Renommer le fichier téléchargé en **`serviceAccountKey.json`** et le placer dans **`backend/`**.
   ⚠️ Ce fichier est secret : ne jamais le partager ni le mettre sur GitHub (il est dans `.gitignore`).

### 12.2 Lancer le serveur Backend

Dans un terminal, depuis le dossier `backend` :

```powershell
cd backend
```

Créer un environnement Python isolé et l'activer :

```powershell
python -m venv venv
```

```powershell
.\venv\Scripts\Activate.ps1
```

Installer PyTorch (version CPU, plus légère) puis les autres bibliothèques :

```powershell
pip install torch --index-url https://download.pytorch.org/whl/cpu
```

```powershell
pip install -r requirements.txt
```

Lancer le serveur (accessible depuis le téléphone grâce à `0.0.0.0`) :

```powershell
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

- Au **premier lancement**, le modèle CLIP (~600 Mo) est téléchargé : patienter (1 à 3 min).
  Le message `Modèle prêt.` s'affiche ensuite.
- Le message `Firestore connecté.` confirme que la clé Firebase est trouvée.
  (Sans clé, le serveur fonctionne en **mode test** avec un stockage en mémoire.)
- Vérifier dans un navigateur : **http://localhost:8000/api/health** puis **http://localhost:8000/docs**.

Lancer les tests automatiques du serveur (facultatif) :

```powershell
python tests/test_api.py
```

> Si Windows bloque `Activate.ps1`, lancer une fois :
> `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`

### 12.3 Préparer l'application Flutter

Dans un **autre** terminal, depuis le dossier `mobile` :

```powershell
cd mobile
```

**a) Générer les dossiers de la plateforme Android** (le code `lib/`, le `pubspec.yaml` et le
`AndroidManifest.xml` déjà fournis ne sont **pas** écrasés) :

```powershell
flutter create --org com.snapquest --project-name snapquest --platforms android .
```

**b) Adapter la configuration Android** (minSdk 23 pour Firebase + « desugaring » pour les notifications) :

```powershell
python tool/patch_android.py
```

**c) Installer les packages :**

```powershell
flutter pub get
```

**d) Relier l'appli à VOTRE projet Firebase** avec FlutterFire (une seule fois) :

```powershell
npm install -g firebase-tools
```

```powershell
firebase login
```

```powershell
dart pub global activate flutterfire_cli
```

```powershell
flutterfire configure --platforms=android
```

Choisir le projet créé en 12.1. Cette commande **remplace** `lib/firebase_options.dart` et ajoute
`android/app/google-services.json`.
(Si `flutterfire` n'est pas reconnu, ajouter `%LOCALAPPDATA%\Pub\Cache\bin` au PATH, comme pour Flutter.)

### 12.4 Lancer l'application

Brancher le téléphone (débogage USB activé, cf. TP1) ou démarrer un émulateur, puis :

```powershell
flutter run
```

**Régler l'adresse du serveur** (onglet *Jeux* → ⚙️, ou *Profil* → ⚙️) :

| Où tourne l'appli ? | Adresse à mettre |
|---|---|
| Émulateur Android | `http://10.0.2.2:8000` (valeur par défaut) |
| Vrai téléphone | `http://<IP du PC>:8000`, ex. `http://192.168.1.20:8000` |

Pour connaître l'IP du PC : commande `ipconfig` → ligne *Adresse IPv4* du Wi-Fi. Le téléphone et le PC
doivent être sur le **même Wi-Fi**. Si ça ne marche pas, autoriser Python dans le **pare-feu Windows**
(réseau privé). Le bouton **« Enregistrer et tester »** confirme la connexion.

### 12.5 Générer l'APK (comme au TP1)

```powershell
flutter build apk --release
```

Le fichier est créé dans `build/app/outputs/flutter-apk/app-release.apk`.

### 12.6 La démo dans le navigateur (sans Android ni Firebase)

Le dossier **`demo_web/`** contient une version **démo** de l'appli, compilée pour le navigateur.
C'est le même code Flutter, avec 3 différences :

- **pas de Firebase** : le compte est simulé (n'importe quel email et un mot de passe de 6 caractères) ;
- **pas de caméra** : des boutons « Envoyer une bonne / mauvaise photo » ou « Choisir une image sur le PC » ;
- **notifications** affichées en bandeau en haut de l'écran, et quelques joueurs fictifs dans le classement.

Le **serveur et l'IA sont les vrais** : chaque photo est réellement analysée par CLIP.

Pour la lancer : suivre d'abord l'étape 12.2 (création de `backend\venv`), puis double-cliquer sur
**`lancer_demo.bat`**. Le navigateur s'ouvre sur **http://localhost:8080**.
Astuce : avec la touche F12 du navigateur, puis l'icône 📱, l'appli s'affiche au format téléphone.

⚠️ La démo sert à **voir et tester** l'appli. Pour la présentation, montrez de préférence la vraie appli
sur un téléphone, car elle seule utilise Firebase, la caméra et les vraies notifications Android.

---

## 13. Scénario de démonstration (pour la présentation)

1. **Inscription** d'un nouveau joueur (prénom, nom, email) → arrivée sur l'accueil (0 point, rang affiché).
2. Fermer et rouvrir l'appli → **connexion automatique**.
3. Montrer **mot de passe oublié** (l'email arrive dans la boîte de réception).
4. Onglet **Jeux** → *Code de la route* → *Partie classique*. La cible s'affiche (ex. « Panneau Stop »).
5. **Mauvaise photo** (ex. photographier un mur) → son d'erreur, l'appli montre ce que l'IA a vu, un cœur en moins.
6. **Bonne photo** : afficher l'image du panneau sur un 2e écran (PC ou autre téléphone) et la photographier → son de victoire, confettis, points, **notification**.
7. Onglet **Classement** : le joueur est monté, **sans recharger**. Onglet **Historique** : la partie apparaît.
8. **Défi chronométré** sur les objets (tasse, chaise, livre... faciles à trouver en salle).
9. **Profil** : statistiques et badges débloqués.
10. Côté serveur : montrer **http://localhost:8000/docs** et les logs ; dans la console Firebase,
    montrer les documents `users` et `history`.

💡 **Astuce** : les images de référence (dans `backend/static/targets/`) peuvent être affichées sur un écran
et photographiées : elles sont toutes reconnues par le modèle. Sur émulateur, utiliser le bouton
**« Choisir dans la galerie »**.

---

## 14. Dépannage

| Problème | Solution |
|---|---|
| `Firebase n'est pas encore configuré` au lancement | Lancer `flutterfire configure` (étape 12.3 d). |
| `Serveur injoignable` dans l'appli | Le serveur tourne-t-il ? Bonne adresse dans les réglages ? Même Wi-Fi ? Pare-feu ? |
| Erreur de build `minSdk` ou `desugaring` | Relancer `python tool/patch_android.py`, puis `flutter clean` et `flutter run`. |
| Le premier appel à l'IA est lent | Normal : le modèle se charge en arrière-plan au démarrage du serveur (`/api/health` → `ai_ready`). |
| `Jeton invalide ou expiré` | Se déconnecter / reconnecter. Vérifier que `serviceAccountKey.json` vient du **même** projet Firebase que l'appli. |
| Le classement est vide | Les joueurs apparaissent après l'inscription (document `users` créé). Vérifier les règles Firestore publiées. |
| L'IA se trompe | Bien cadrer l'objet, de près, avec de la lumière. La confiance minimale (30 %) se règle avec la variable `MIN_CONFIDENCE`. |
| Pas de notification | Android 13+ : accepter la permission ; sinon *Paramètres → Applications → SnapQuest → Notifications*. |
| Version de package incompatible | Lancer `flutter pub upgrade --major-versions`. |
| `flutter analyze` affiche « material.dart is deprecated » | Simple *info* dans les versions très récentes de Flutter (≥ 3.47) : ce n'est pas une erreur, l'appli fonctionne. |

---

## 15. Pistes d'amélioration

- Déployer le serveur en ligne (Render, Railway, Google Cloud Run) pour jouer sans le PC.
- Utiliser un modèle plus précis (ex. `openai/clip-vit-large-patch14`) si le serveur a un GPU.
- Ajouter un mode multijoueur / défis entre amis, un classement hebdomadaire.
- Mode sombre, traduction en arabe et en anglais.
- Sauvegarder les photos gagnantes (Firebase Storage) pour faire un album.

---

## 16. Glossaire

- **APK** : fichier d'installation d'une appli Android.
- **Asset** : fichier (image, son) embarqué dans l'appli et déclaré dans `pubspec.yaml`.
- **Endpoint / route** : une adresse de l'API (ex. `/api/games`).
- **FastAPI** : framework Python pour créer des API web rapidement, avec documentation automatique.
- **Hugging Face** : site qui héberge des modèles d'IA pré-entraînés (dont CLIP).
- **Provider** : package Flutter pour rendre un objet (service) accessible à tous les écrans.
- **SDK Admin Firebase** : bibliothèque côté serveur avec tous les droits sur Firebase.
- **Session (de jeu)** : une partie en cours, mémorisée par le serveur.
- **Softmax** : fonction mathématique qui transforme des scores en probabilités qui font 100 %.
- **Transaction** : groupe d'écritures en base de données qui réussissent toutes ou échouent toutes.
- **uid** : identifiant unique d'un utilisateur Firebase.
- **Zero-shot** : classer sans entraînement spécifique, grâce à des descriptions textuelles.

---

*Images de référence : Wikipédia / Wikimedia Commons (licences libres CC). Modèle : CLIP © OpenAI (licence MIT).*
