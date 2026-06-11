# fitness_tracker

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Backend server starten

Die App speichert standardmaessig lokal (SharedPreferences).
Server-Speicherung ist optional und kann per Build-Flag aktiviert werden:

```bash
flutter run --dart-define=ENABLE_SERVER_STORAGE=true -d chrome
```

Ohne dieses Flag wird kein Login benoetigt und es werden keine Server-Requests ausgefuehrt.

```bash
cd server
dart pub get
# Option A: direkt im Terminal setzen
# export DATABASE_URL='postgres://postgres:postgres@localhost:5432/fitness_tracker'
# export DB_SSL_MODE=disable

# Option B: server/.env anlegen (siehe server/.env.example)
# DATABASE_URL=postgres://postgres:postgres@localhost:5432/fitness_tracker
# DB_SSL_MODE=disable
# JWT_SECRET=dev-secret

dart run bin/server.dart
```

Hinweise:
- `DATABASE_URL` ist Pflicht.
- Die Platzhalter aus `server/.env.example` sind nicht direkt lauffaehig und muessen ersetzt werden.
- Wenn zuerst `host` oder ein anderer Platzhalter im Fehler auftaucht, ueberschreibt meist noch eine alte Shell-Variable die Werte aus `server/.env`. Mit `unset DATABASE_URL DB_SSL_MODE` loeschen und neu starten.
- Wenn `Connection refused` fuer `localhost:5432` erscheint, laeuft Postgres lokal noch nicht.
- `DB_SSL_MODE` ist optional (`require` Standard, alternativ `disable` oder `verifyFull`).
- Shell-Variablen haben Vorrang vor Werten aus `server/.env`.
