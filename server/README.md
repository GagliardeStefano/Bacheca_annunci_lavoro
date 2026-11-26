# Bacheca Annunci Lavoro – Server

Backend REST sviluppato in **Dart** con **Shelf** per il corso di **Enterprise Mobile Application Development 2026/2027**.

Gestisce autenticazione delle aziende, pubblicazione e consultazione degli annunci di lavoro e ricezione delle candidature con upload dei CV (persistenza locale in `data/db.json` e `data/uploads/`).

## Avvio

Con Dart SDK:
```bash
dart pub get
dart run bin/server.dart
```

Il server è in ascolto sulla porta `8080` (configurabile tramite variabile d'ambiente `PORT`; cartella dati configurabile tramite `DATA_DIR`).

## Endpoint principali
* `GET /api/health` – Verifica stato del server.
* `POST /api/auth/register`, `POST /api/auth/login`, `POST /api/auth/logout`, `GET /api/auth/me` – Autenticazione aziende.
* `GET /api/jobs`, `GET /api/jobs/<id>`, `POST /api/jobs`, `GET /api/my/jobs` – Gestione annunci.
* `POST /api/jobs/<id>/applications`, `GET /api/jobs/<id>/applications`, `GET /api/applications/<id>/cv` – Candidature e download CV.

## Autore
* **Nome:** Stefano Gagliarde
* **Matricola:** NF22500195
