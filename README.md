# 🌴 Voyage App — vacances, voyages & week-ends

Application Android (Flutter) pour ne rien oublier avant le départ et calculer le budget,
partagée en temps réel entre plusieurs téléphones (toi + Pascal + amis).

## Fonctionnalités

- **Prépa** : destination, dates du séjour, participants (amis inclus), checklist « à ne pas oublier », critères personnalisés ajoutables à volonté
- **Trajet** : étapes/correspondances, moyens de transport combinés (voiture, avion, train, ferry, bus), coût des billets/carburant/péages, **choix du véhicule pour le terrestre** (Audi A5 TDI 163 cv micro-hybride perso pré-renseignée, ou autre véhicule) **avec budget carburant prévu sur place** (ex: véhicule de location, ⛽ inclus dans le total trajet), **n° de vol avec durée et suivi de statut via tracker** (retard/annulation), **ferry : nom du navire + n° de billets**, **échéance d'enregistrement/check-in avec compte à rebours** (rétro-planning avant embarquement), **transferts taxi/bus/bateau avec pourboire, coût et mode de paiement**, hébergements (coût, taxe de séjour, draps/serviettes à prévoir), aliments emportés vs achetés sur place, réservations restos/spectacles
- **Alertes page d'accueil** : bannière rouge en haut de l'accueil en cas de retard ≥ 15 min, d'annulation, ou d'échéance de check-in imminente/dépassée ; statuts de vol rafraîchis automatiquement toutes les 15 min
- **Bagages** : liste par catégorie, cochable, poids par article avec pèse-bagages, limites cabine/soute, « qui emporte quoi » pour éviter les doublons entre amis
- **Budget** : dépenses avec payeur, mode de paiement (virement, CB, espèces, chèque), catégorie, bénéficiaires ; **paiement en plusieurs fois** (échéancier personnalisable : montant, date, mode et case « réglé » par échéance — utile pour restos, locations de logement ou de véhicule) ; totaux automatiques par catégorie et **balance entre participants** (qui doit combien à qui, en ne comptant que les échéances réellement réglées)
- **Météo** : prévisions jour par jour de la période du séjour (Open-Meteo, gratuit) avec conseil vestimentaire, et taux de change de la devise de la destination
- **Partage temps réel** : partage du voyage par email — les deux téléphones se synchronisent instantanément (Firestore)

## Compilation

Prérequis : [Flutter SDK](https://docs.flutter.dev/get-started/install) installé.

```bash
cd voyage_app
flutter pub get
flutter build apk --release        # APK à installer sur les téléphones
```

## Configuration Firebase (obligatoire pour la synchro temps réel)

1. Créer un projet sur [console.firebase.google.com](https://console.firebase.google.com)
2. Ajouter une application Android avec le package `com.example.voyage_app`
3. Télécharger `google-services.json` et le placer dans `android/app/`
4. Activer **Authentication → Email/Password** et **Cloud Firestore** (mode test puis règles de production : `allow read, write: if request.auth != null && resource.data.memberUserIds.hasAny([request.auth.uid])` sur la collection `trips`, et accès libre en lecture/écriture sur `users` pour la résolution d'email — à restreindre ensuite si besoin)
5. (Optionnel) Pour le **tracker de vols en temps réel** : créer une clé gratuite sur [aviationstack.com](https://aviationstack.com) puis compiler avec :
   ```bash
   flutter build apk --release --dart-define=AVIATIONSTACK_KEY=ta_cle
   ```
   Sans clé, l'app fonctionne mais affiche uniquement les statuts saisis manuellement.
6. `flutter run` ou rebuild l'APK

## Utilisation

1. Chacun crée un compte (email + mot de passe) dans l'app
2. Créer un voyage, définir destination + dates
3. Depuis l'accueil, icône **partager** → entrer l'email du compte de Pascal : le voyage apparaît instantanément chez lui, et toute modification est visible des deux côtés en temps réel
4. Ajouter des amis comme simples participants (sans compte) pour la liste de bagages et la balance
