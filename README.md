<div align="center">

<img src="assets/icon/app_icon.png" width="112" alt="Obsidian app icon" />

# Obsidian

**A private vault for the things that matter.**
Links, photos, passwords, notes, IDs and files, locked away on your phone,
with an AI guardian that can find anything and read your files for you.

![Flutter](https://img.shields.io/badge/Flutter-Android-0A0A0A?logo=flutter&logoColor=white)
![Storage](https://img.shields.io/badge/storage-SQLCipher%20AES--256-0A0A0A)
![Offline first](https://img.shields.io/badge/offline-first-0A0A0A)
![Personal project](https://img.shields.io/badge/personal-project-6D28D9)

</div>

<p align="center">
  <a href="docs/showreel/obsidian-showreel.mp4"><img src="docs/showreel/poster.webp" width="100%" alt="Watch the 60-second Obsidian showreel" /></a>
  <br /><sub><a href="docs/showreel/obsidian-showreel.mp4">▶ Watch the 60-second showreel</a> · real app footage, voice-over and sound effects by ElevenLabs, original score</sub>
</p>

<p align="center">
  <img src="docs/screenshots/login.png" width="24%" alt="Lock screen" />
  <img src="docs/screenshots/home.png" width="24%" alt="Home" />
  <img src="docs/screenshots/obsidia.png" width="24%" alt="Obsidia, the AI assistant" />
  <img src="docs/screenshots/obsidia-chat.png" width="24%" alt="Obsidia answering" />
</p>
<p align="center">
  <img src="docs/screenshots/passwords.png" width="24%" alt="Passwords and vault health" />
  <img src="docs/screenshots/add.png" width="24%" alt="Add to your vault" />
</p>

## What it is

Obsidian keeps the things you can't afford to lose (the links you keep going
back to, photos that mean something, account logins, recovery codes and Wi-Fi
details) in one place that only you can open.

Everything lives in an encrypted database on the phone. There's no account, no
sync and no server. The only thing that ever talks to the internet is
**Obsidia**, the optional AI assistant, and only when you use it.

## Features

### 🔗 Links
Save articles, docs and sites with a note on why they matter. Search, star
favorites, swipe to delete (with undo).

### 🖼️ Photos
An encrypted gallery, apart from your phone's camera roll.
- Masonry grid grouped by month, full-screen viewer with pinch and double-tap zoom
- **Folders** to organize trips, people and moments
- **Multi-select**: move, favorite or delete many photos at once
- Captions and favorites
- **Save to phone**: copy one photo, a selection or a whole folder to an
  "Obsidian" album in your gallery. It asks first, since that copy sits
  outside the vault, unencrypted

### 🔑 Passwords
- **Vault health** flags weak and reused passwords
- Built-in **password generator**
- Copied passwords **wipe themselves from the clipboard** after 30 seconds,
  and are marked sensitive so Android 13+ keeps them out of its clipboard preview

### 📝 Secure notes
For everything that isn't a link or a login: backup codes, Wi-Fi passwords, ID
and licence numbers.
- Copy any single line with one tap
- **Sensitive** notes stay blurred until revealed, then blur again after a minute

### 🪪 Wallet
IDs, passports, licences and bank cards, tucked into each other like a real
wallet.
- Photo the **front and back**; tap a card to turn it over
- **AI scan**: snap the front and back and Obsidia fills in the type, number,
  name and expiry date by itself (it never overwrites what you typed)
- Number masked until you reveal it; every field copies with one tap
- **Show full screen** to hold it up at a counter
- **Expiry heads-up** on Home 60 days before a card lapses, and in red once it has

### 📁 Files
Contracts, insurance, tax returns, spreadsheets: any file you can't afford to
lose, encrypted on the phone.
- **Opens right in the app**: PDFs page by page, Excel sheets and CSVs as
  tables (with sheet tabs), Word documents and text files as text
- **Open in…** any other app when you need to edit; the plain copy it gets is
  wiped the moment the vault locks
- **Save a copy** to Downloads or Drive, rename it, add a note, star it
- **Pull out logins and notes**: Obsidia reads a PDF, Word, Excel or text
  file and suggests what to save

### 🔍 Search everything
One search across links, logins, notes, cards, files, folders and photo captions. It
never searches passwords, card numbers or the contents of sensitive notes.

### ✨ Obsidia, the AI guardian
A chat assistant that knows your vault's *shape* but never its secrets.
- *"Which passwords should I change?"*, *"Where did I save my Wi-Fi details?"*,
  *"What's in my vault?"*
- Items it mentions appear as **tappable chips** that open them
- Replies stream in live; the conversation is wiped the moment the vault locks

### 📥 Import a file
Hand Obsidia a **text file, PDF or image** (even a screenshot or a scanned
page). It pulls out the logins, links and notes inside, and you review and tick
what to keep before anything is saved. Items you already have are left unticked.

### 🙂 Face unlock
Unlock with a look, entirely on-device. It works on any phone, including ones
whose own face unlock isn't available to apps. It needs a blink, so a photo
won't pass, and your PIN is always one tap away.

### 🗑️ Recently deleted
Nothing is gone the moment you delete it. Every delete asks first, and links,
logins, notes, photos, cards and files then wait in Recently deleted for 30
days, ready to restore, before they're erased for good (photo files included).

### 💾 Backup & restore
The whole vault (photos, cards and files included) in a single `.obsidian` file, encrypted
with a password you choose. Restoring is all-or-nothing, so a failed restore
never leaves you with half a vault.

## Privacy & security

| | |
|---|---|
| **Database** | SQLCipher (AES-256); the key is random and kept in the Android Keystore |
| **Photos, cards & files** | Each file encrypted with AES-256-GCM under a separate Keystore key; the pickers' temporary copies are deleted |
| **Opening elsewhere** | Another app gets a temporary plain copy through a private content link; it's wiped when the vault locks or opens |
| **PIN** | PBKDF2-HMAC-SHA256 with a random salt. After 5 wrong tries the wait grows from 30 s up to 15 min |
| **Auto-lock** | Immediately, or after 30 s, 1 min or 5 min in the background |
| **App switcher** | Optional blank preview, which also blocks screenshots |
| **Face unlock** | Front camera + ML Kit face detection + MobileFaceNet, all on the phone. Only a numeric face signature is stored (in the Keystore), never a photo |
| **Backups** | AES-256-GCM, key derived from your backup password (PBKDF2, 310,000 rounds) |

**What leaves the phone, and when:**

| You use… | What is sent | Never sent |
|---|---|---|
| Obsidia chat | Names, websites, dates, password-health flags and the notes you add to links and files | Passwords, usernames, secure note contents, card numbers, names on cards, file contents |
| Import a file | The file's text (or the image) you chose to import | Anything else in your vault |
| Fill in a card | The photos of that card | Anything else in your vault |
| Anything else | Nothing | |

Obsidia uses **Groq** first, then **Gemini**. **OpenAI** is the last resort,
used only if both of the others fail or hit their limits. Images, scanned
PDFs and card photos go only to providers that can read them (Gemini, OpenAI).

## Design

Black and white, on purpose: white paper, ink type and controls, red and green
only for status, and flat surfaces with no shadows. The one splash of colour is
the purple crystal **Guardian**, the vault's mascot and Obsidia's face.

## Tech stack

- **Flutter** (Android-first) with **Riverpod** and **go_router**
- **SQLite** via `sqflite_sqlcipher`, with versioned migrations
- `flutter_secure_storage` for Keystore-backed secrets
- `camera` + `google_mlkit_face_detection` + `tflite_flutter` for Face unlock
- `gal` to save photos to the phone's gallery
- `pdfrx` to read and show PDFs, `archive` + `xml` to read Word and Excel
  files, `image` for photos
- `http` streaming to OpenAI-compatible chat APIs for Obsidia

## Project structure

```
lib/
  app/            App root, router, route paths
  core/           Theme, database, security, encrypted storage, backup codec,
                  document readers, platform channels, utils, shared widgets
  features/       One folder per feature (domain / data / application / presentation)
    welcome/      First-run introduction
    auth/         PIN setup, login, lockout, auto-lock
    face_unlock/  On-device face enrollment and unlock
    home/         Vault dashboard
    shell/        Floating tab bar + quick add
    links/        Saved links
    memories/     Encrypted photos: folders, multi-select, viewer
    passwords/    Logins, vault health, password generator
    notes/        Secure notes
    wallet/       IDs and cards: photos, numbers, expiry dates
    files/        Encrypted files with in-app previews
    trash/        Recently deleted, erased after 30 days
    search/       One search across the whole vault
    assistant/    Obsidia, the AI assistant
    import/       Read a file and turn it into vault items
    settings/     Security preferences and vault overview
    backup/       Password-encrypted backup and restore
assets/
  images/         The Guardian mascot
  icon/           App icon
  models/         MobileFaceNet face model (+ its licence)
```

## Getting started

Obsidia needs at least one AI key. Copy `.env.example` to `.env.local` (it's
gitignored) and fill in any of `GROQ_AI_API_KEY`, `GEMINI_AI_API_KEY` or
`OPENAI_API_KEY`. Without keys the app still works fully; Obsidia just shows as
offline.

```sh
# Run on a device or emulator
flutter run --dart-define-from-file=.env.local

# Build an APK for an arm64 phone (output in build/app/outputs/flutter-apk/)
flutter build apk --release --split-per-abi --dart-define-from-file=.env.local

# Tests
flutter test
```

The VS Code launch config already passes `--dart-define-from-file=.env.local`.

> **Keep built APKs to yourself.** The AI keys are compiled into the app, so
> anyone with the file could extract them.

## Credits

- Face model: [MobileFaceNet](https://github.com/MCarlomagno/FaceRecognitionAuth),
  BSD 3-Clause (see `assets/models/LICENSE-mobilefacenet.txt`)
- Face detection: Google ML Kit
- Typeface: [Manrope](https://github.com/sharanda/manrope)

---

<p align="center"><sub>A personal project. Not published or distributed.</sub></p>
