# Obsidian

A personal, offline vault for the things that matter: important links, memory photos, and account credentials. Everything stays on the device.

Design: black & white. White paper, ink type and controls, red/green for status only, and the purple Guardian mascot as the one splash of colour. Flat, no shadows.

## Stack

- Flutter (Android-first), Riverpod, go_router
- SQLite (SQLCipher, AES-256) for app data; the key lives in the Android Keystore
- PIN hashed with PBKDF2-HMAC-SHA256; secrets held in the Android Keystore via `flutter_secure_storage`
- Optional biometric unlock via `local_auth`
- Copied passwords are wiped from the clipboard after 30 seconds
- Photos are AES-256-GCM encrypted on disk (separate Keystore key); picker temp copies are purged
- Backups: one `.obsidian` file, AES-256-GCM with a PBKDF2 key from a backup password; restore is all-or-nothing

## Structure

```
lib/
  app/        App root, router, route paths
  core/       Theme, database, security, utils, shared widgets
  features/   One folder per feature (data / application / presentation)
    welcome/  First-run introduction
    auth/     PIN setup, login, auto-lock
    home/     Vault dashboard
    shell/    Floating tab bar + quick add
    links/    Saved links
    passwords/ Logins, vault health, password generator
    memories/ Encrypted photo gallery with folders, and viewer
    settings/ Security preferences and vault overview
    backup/   Password-encrypted backup and restore
```

## Run

```sh
flutter run
```

## Test

```sh
flutter test
```
