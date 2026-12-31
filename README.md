<div align="center">

# 🏥 MyTicket

**Ticket virtuel et gestion des files d'attente à l'hôpital**

Réservez depuis votre téléphone, suivez votre tour, arrivez au bon moment.

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-DD2C00?style=for-the-badge&logo=firebase&logoColor=white)
![Android](https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)

*Projet de développement mobile (sujet n° 13) · Faculté des Sciences d'Oujda · 2026–2027*

[Fonctionnalités](#-fonctionnalités) · [Captures](#-captures-décran) · [Installation](#-installation) · [Auteurs](#-auteurs)

</div>

---

## 🔄 Comment ça marche

```mermaid
flowchart LR
    A[📅 Réserver un créneau] --> B[🔑 Recevoir un code]
    B --> C[🏥 Arriver à l'hôpital]
    C --> D[✅ Présence confirmée]
    D --> E[🎫 Ticket A001]
    E --> F[🔔 Votre tour approche]
```

## ✨ Fonctionnalités

| 👤 Patient (arabe / français) | 🧑‍⚕️ Administration (un compte par spécialité) | 📺 Affichage public |
|---|---|---|
| Spécialités et médecins<br>Créneaux libres<br>Saisie du nom au clavier ou à la voix<br>Code de réservation<br>Annulation<br>3 rendez-vous à venir au maximum<br>Rappels la veille à 18 h et 2 h avant<br>Position dans la file et alerte | Actions de 08:30 à 17:30<br>Confirmation avec le code<br>Appel, absence, fin de consultation<br>Priorité aux urgences (appui long)<br>Ajout de médecins<br>Suppression des données des jours passés<br>Calendrier par médecin | Appels du jour<br>Médecin et salle<br>Filtre par spécialité<br>Annonce vocale |

## 📱 Captures d'écran

### Espace patient

<table>
<tr><th>Accueil (français)</th><th>Accueil (arabe)</th><th>Médecins</th></tr>
<tr><td align="center"><img src="docs/captures/accueil.jpg" width="230" alt="Accueil (français)"></td><td align="center"><img src="docs/captures/accueil_ar.jpg" width="230" alt="Accueil (arabe)"></td><td align="center"><img src="docs/captures/medecins.jpg" width="230" alt="Médecins"></td></tr>
<tr><th>Prise de rendez-vous</th><th>Confirmation</th><th>Mes rendez-vous</th></tr>
<tr><td align="center"><img src="docs/captures/rendezvous.jpg" width="230" alt="Prise de rendez-vous"></td><td align="center"><img src="docs/captures/confirmation.jpg" width="230" alt="Confirmation"></td><td align="center"><img src="docs/captures/mes_rendezvous.jpg" width="230" alt="Mes rendez-vous"></td></tr>
</table>

### Administration et affichage

<table>
<tr><th>Connexion</th><th>File du médecin</th><th>Ticket et alerte</th></tr>
<tr><td align="center"><img src="docs/captures/login.jpg" width="230" alt="Connexion"></td><td align="center"><img src="docs/captures/admin.jpg" width="230" alt="File du médecin"></td><td align="center"><img src="docs/captures/ticket.jpg" width="230" alt="Ticket et alerte"></td></tr>
<tr><th>Calendrier</th><th>Affichage public</th></tr>
<tr><td align="center"><img src="docs/captures/calendrier.jpg" width="230" alt="Calendrier"></td><td align="center"><img src="docs/captures/affichage.jpg" width="230" alt="Affichage public"></td></tr>
</table>

## 🚀 Installation

Prérequis : Flutter (Dart 3.13.5 ou plus), Android Studio, un téléphone ou un émulateur Android, une connexion Internet.

```bash
git clone https://github.com/fatimaezahra-bimouhen/hospital_queue.git
cd hospital_queue
flutter pub get
flutter run
```

Générer l'APK :

```bash
flutter build apk --release
```

Le fichier se trouve dans `build/app/outputs/flutter-apk/app-release.apk`.

## 🔥 Firebase

L'application utilise Cloud Firestore et Firebase Authentication (e-mail / mot de passe).

Comptes d'administration : `admin@myticket.ma`, `cardiologie@myticket.ma`, `pediatrie@myticket.ma`, `dermatologie@myticket.ma`, `generale@myticket.ma`. Les mots de passe ne sont pas publiés ; ils sont transmis séparément à l'encadrant.

## 🗂️ Structure

```
lib/
├── models/     données (médecin, spécialité, ticket)
├── screens/    interfaces
├── services/   Firestore, file d'attente, notifications, voix
└── main.dart
test/           tests unitaires (flutter test)
```

## 🔒 Sécurité

Les règles Firestore se trouvent dans `firestore.rules`. La connexion anonyme doit être activée dans Firebase Authentication.

## 🧪 Données

Toutes les données sont fictives (démonstration).

## 👩‍💻 Auteurs

- Fatima Ez-zahra Bimouhen ([@fatimaezahra-bimouhen](https://github.com/fatimaezahra-bimouhen))
- Soukayna Adrissi ([@adrissi658-tech](https://github.com/adrissi658-tech))
