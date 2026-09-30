# Obsidian

A personal, offline vault for the things that matter: important links, memory photos, and account credentials. Everything stays on the device.

## Stack

- Flutter (Android-first), Riverpod, go_router
- SQLite for app data (coming with the first vault feature)
- PIN hashed with PBKDF2-HMAC-SHA256; secrets held in the Android Keystore via `flutter_secure_storage`
- Optional biometric unlock via `local_auth`

## Structure

```
lib/
  app/        App root, router, route paths
  core/       Theme, security primitives, shared widgets
  features/   One folder per feature (data / application / presentation)
    welcome/  First-run introduction
    auth/     PIN setup, login, auto-lock
    home/     Post-unlock landing
```

## Run

```sh
flutter run
```
