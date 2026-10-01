# Obsidian

A personal, offline vault for the things that matter: important links, memory photos, account credentials and secure notes. Everything stays on the device; the only thing that ever goes online is Obsidia, the optional AI assistant.

Design: black & white. White paper, ink type and controls, red/green for status only, and the purple Guardian mascot as the one splash of colour. Flat, no shadows.

## Stack

- Flutter (Android-first), Riverpod, go_router
- SQLite (SQLCipher, AES-256) for app data; the key lives in the Android Keystore
- PIN hashed with PBKDF2-HMAC-SHA256; secrets held in the Android Keystore via `flutter_secure_storage`
- Optional Face unlock, all on-device: front camera + ML Kit face detection + a MobileFaceNet model (`assets/models`, BSD-3). Needs a blink so a photo won't pass; only a numeric face signature is stored, in the Keystore
- Copied passwords are wiped from the clipboard after 30 seconds
- Photos are AES-256-GCM encrypted on disk (separate Keystore key); picker temp copies are purged
- Backups: one `.obsidian` file, AES-256-GCM with a PBKDF2 key from a backup password; restore is all-or-nothing
- Obsidia (AI assistant): streams from Groq, then Gemini; OpenAI is the last resort, used only when both fail or hit their limits. It is sent names and metadata only, never passwords, usernames or note contents, and the chat is wiped when the vault locks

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
    memories/ Encrypted photo gallery: folders, multi-select, viewer
    notes/    Secure notes, with sensitive ones masked until revealed
    search/   One search across the whole vault
    assistant/ Obsidia, the AI assistant
    settings/ Security preferences and vault overview
    backup/   Password-encrypted backup and restore
```

## Run

Obsidia needs at least one API key. Copy `.env.example` to `.env.local` (gitignored), fill it in, then:

```sh
flutter run --dart-define-from-file=.env.local
```

The VS Code launch config passes this flag already. Without keys the app works fully; Obsidia just shows as offline.

## Test

```sh
flutter test
```
