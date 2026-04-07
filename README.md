# Mac Cleaner

Native **macOS** app (Swift / SwiftUI) for reviewing disk-space candidates and cleaning **local files** and **Docker images**. Two tabs: **Files** and **Docker**.

**System requirements:** macOS **13** (Ventura) or later, **Swift** toolchain (e.g. Xcode Command Line Tools or Xcode).

The UI is localized for several European languages (see `Sources/**/Resources/*.lproj`).

---

## What the app does

### Files tab

- **Scan** — using selected **presets** (e.g. user caches/logs under `~/Library`, Xcode DerivedData / Archives / CoreSimulator Caches, user temp folder, optional system caches/logs that need administrator) builds a list of **candidates** (first level of subdirectories under each root, with aggregated size).
- **Cloud safety** — by default skips e.g. `~/Library/Mobile Documents`, `~/OneDrive`, `~/OneDrive - …`, Dropbox, Google Drive; iCloud files marked “not downloaded” are not forced to download.
- **Risk 1–5** — each item shows a risk score; you can filter “up to risk level”.
- **Clean selected** — normal paths go to **Trash** (`NSWorkspace.recycle`). Paths requiring root are removed with **one** administrator prompt (`osascript`), only if the path matches an **allowlist** (including `/Library/Caches/`, `/private/var/log/`, `/private/tmp/`, `/tmp/`).
- **Session summary** — approximate total size processed this session (MB/GB); for Trash, notes that space on the volume often appears only after **emptying Trash**.
- **Empty Trash** — separate action with **two** confirmation steps; prefers **Finder** (AppleScript), with a fallback via `FileManager`.
- File-clean errors appear in a **scrollable sheet** instead of one huge alert.

### Docker tab

- Talks to **Docker Desktop** via the `docker` CLI (daemon must be running).
- **Scan** — finds images **not referenced by any container** (including stopped): “unused” in the sense of container references, not “whether you still need it for builds”.
- List shows size and **risk** (2 — dangling `<none>` layers, 3 — tagged but unused); **Clean selected** runs `docker rmi` for selected references.
- **Note:** removing an image does not remove Docker volumes; some images cannot be deleted if used as layers of others — errors show in the sheet.

### macOS permissions (important)

- Fuller access to `~/Library` often needs **Full Disk Access** (*System Settings → Privacy & Security → Full Disk Access*).
- **Emptying Trash** via Finder may require **Automation** (Mac Cleaner / Terminal → Finder).

---

## Project layout (Swift Package)

| Item | Description |
|------|-------------|
| `Package.swift` | SPM package, executable product `MacCleaner` |
| `Sources/MacCleanerCore/` | Logic: scan, clean, Docker CLI, models, view models |
| `Sources/MacCleaner/` | SwiftUI: tabs, views, error sheet |
| `Tests/MacCleanerTests/` | Unit tests (allowlist, cloud, presets, Docker size parser) |
| `scripts/build-release-app.sh` | Release build + `.app` bundle into `dist/` |
| `scripts/generate-app-icon.sh` | Builds `AppIcon.icns` from `AppIconSource.png` |

---

## Build (on this Mac)

From the repo root:

```bash
cd /path/to/mac-cleaner

# Debug (fast build)
swift build

# Run from terminal
swift run MacCleaner
```

**Release** (optimizations, typical “real” build):

```bash
swift build -c release
# Binary:
"$(swift build -c release --show-bin-path)/MacCleaner"
```

**`.app` bundle** (Finder / Dock):

```bash
./scripts/build-release-app.sh
open dist/MacCleaner.app
```

Optional **ad-hoc codesign** (often reduces first-run Gatekeeper friction):

```bash
codesign --force --deep --sign - dist/MacCleaner.app
```

**Tests:**

```bash
swift test
```

**Xcode:** *File → Open* → select `Package.swift`, scheme **MacCleaner**, *Run*.

---

## Building / running on **another** Mac

### 1. CPU architecture (Apple Silicon vs Intel)

`swift build` targets the **CPU of the machine you compile on**:

- Built on **M1/M2/M3…** → usually **arm64** — often **won’t run** on **Intel** Macs as-is.
- Built on **Intel** → usually **x86_64** — may run on **Apple Silicon** under **Rosetta**, but an **arm64** build is safer.

**Simplest approach:** on the target Mac install **Xcode** or **Command Line Tools**, clone the repo, and run the same build (`swift build -c release` or `./scripts/build-release-app.sh`) so the architecture always matches.

A **universal binary (arm64 + x86_64)** can be produced with `lipo` from two separate builds (advanced; for personal use, per-machine builds are enough).

### 2. What to copy

Easiest: the whole bundle:

```text
dist/MacCleaner.app
```

(or the executable from `swift build -c release --show-bin-path` if you don’t need `.app`).

### 3. Gatekeeper and “unidentified developer”

macOS may block apps downloaded from the web or copied from another machine.

- **Right-click → Open** on first launch, or *System Settings → Privacy & Security* and allow.
- **Ad-hoc codesign** after copying (on **that** Mac):

  ```bash
  codesign --force --deep --sign - /path/to/MacCleaner.app
  ```

- Wider distribution: **Apple Developer Program** + **notarization** (`notarytool`) — separate process beyond this README.

### 4. Dependencies on the other Mac

- **Files tab only:** Docker not required. Still need **macOS 13+** matching the binary.
- **Docker tab:** **Docker Desktop** (or working daemon + `docker` on PATH) and the same permissions/automation as above.

### 5. `docker` path in a GUI app

The app runs `docker` via `env` with an extended `PATH` (Homebrew, `Docker.app`, etc.). If the CLI lives in an unusual place, add it to your shell profile **or** use standard Docker Desktop.

---

## Limitations and safety

- The app **does not replace** backups or careful judgment about what to delete. Some paths under `~/Library` and Trash are protected — operations fail with messages.
- **Administrator** mode is only for allowlisted paths; you still enter your password.
- Docker “unused image” scan is a **container-reference heuristic**; review the list before bulk removal.

---

## License

**MIT** — see [`LICENSE`](LICENSE). You may use, modify, and distribute the code (including commercially), provided you keep the copyright notice and disclaimer.

<br>
<br>

---

<br>

# Mac Cleaner — wersja polska

Natywna aplikacja **macOS** (Swift / SwiftUI) do przeglądania kandydatów na zwolnienie miejsca na dysku oraz pomocniczego czyszczenia **plików lokalnych** i **obrazów Docker**. Działa w dwóch zakładkach: **Pliki** i **Docker**.

**Wymagania systemowe:** macOS **13** (Ventura) lub nowszy, zainstalowane narzędzia **Swift** (np. z Xcode Command Line Tools lub Xcode).

Interfejs jest zlokalizowany na kilka języków europejskich (katalogi `Sources/**/Resources/*.lproj`).

---

## Co robi aplikacja

### Zakładka „Pliki”

- **Skan** — wg wybranych **presetów** (m.in. cache i logi użytkownika w `~/Library`, Xcode DerivedData / Archives / CoreSimulator Caches, katalog tymczasowy użytkownika, opcjonalnie cache i logi systemowe wymagające administratora) buduje listę **kandydatów** (pierwszy poziom podkatalogów w danym korzeniu + zsumowany rozmiar).
- **Ochrona chmury** — domyślnie pomijane są m.in. `~/Library/Mobile Documents`, `~/OneDrive`, `~/OneDrive - …`, Dropbox, Google Drive; pliki iCloud ze statusem „nie pobrano” nie są wymuszane do pobrania.
- **Ryzyko 1–5** — przy każdej pozycji widać ocenę; można filtrować „do poziomu ryzyka”.
- **Wyczyść zaznaczone** — zwykłe ścieżki są przenoszone do **Kosza** (`NSWorkspace.recycle`). Ścieżki wymagające uprawnień roota są usuwane **jednym** promptem administratora (`osascript`), wyłącznie jeśli ścieżka pasuje do **allowlist** (m.in. `/Library/Caches/`, `/private/var/log/`, `/private/tmp/`, `/tmp/`).
- **Podsumowanie sesji** — szacunkowy łączny rozmiar przetworzonych danych w tej sesji (MB/GB); przy Koszu jest dopisek, że miejsce na wolumenie często pojawia się dopiero po **opróżnieniu Kosza**.
- **Opróżnij Kosz** — osobna akcja z **dwoma** krokami potwierdzenia; stara się użyć **Findera** (AppleScript), z zapasową ścieżką przez `FileManager`.
- Błędy czyszczenia plików pokazywane są w **arkuszu** z przewijaniem (nie jako jeden olbrzymi alert).

### Zakładka „Docker”

- Łączy się z **Docker Desktop** przez CLI `docker` (daemon musi działać).
- **Skan** — wyszukuje obrazy, do których **nie odnosi się żaden kontener** (również zatrzymany): „nieużywane” w sensie referencji kontenerów, nie „czy przyda Ci się do builda”.
- Lista z rozmiarem, **ryzykiem** (2 — warstwy wiszące `<none>`, 3 — otagowane, ale bez kontenerów), **Wyczyść zaznaczone** uruchamia `docker rmi` dla zaznaczonych referencji.
- **Uwaga:** usunięcie obrazu nie usuwa wolumenów Dockera; część obrazów może nie dać się skasować, jeśli są używane jako warstwy innych obrazów — wtedy zobaczysz błędy w arkuszu.

### Uprawnienia macOS (ważne)

- Pełniejszy dostęp do `~/Library` często wymaga **Pełnego dostępu do dysku** (*Ustawienia systemowe → Prywatność i bezpieczeństwo → Pełny dostęp do dysku*).
- **Opróżnianie Kosza** przez Findera może wymagać zgody na **Automatyzację** (Mac Cleaner / Terminal → Finder).

---

## Struktura projektu (Swift Package)

| Element | Opis |
|--------|------|
| `Package.swift` | Pakiet SPM, produkt wykonywalny `MacCleaner` |
| `Sources/MacCleanerCore/` | Logika: skan, czyszczenie, Docker CLI, modele, View Modele |
| `Sources/MacCleaner/` | SwiftUI: taby, widoki, arkusz błędów |
| `Tests/MacCleanerTests/` | Testy jednostkowe (allowlist, chmura, presety, parser rozmiaru Docker) |
| `scripts/build-release-app.sh` | Build Release + pakiet `.app` do katalogu `dist/` |
| `scripts/generate-app-icon.sh` | Budowa `AppIcon.icns` z `AppIconSource.png` |

---

## Jak zbudować (na tym komputerze)

Z katalogu repozytorium:

```bash
cd /ścieżka/do/mac-cleaner

# Debug (szybki build)
swift build

# Uruchomienie z terminala
swift run MacCleaner
```

**Release** (optymalizacje, sensowny build „do użytku”):

```bash
swift build -c release
# Binarka:
"$(swift build -c release --show-bin-path)/MacCleaner"
```

**Pakiet aplikacji `.app`** (Finder / Dock):

```bash
./scripts/build-release-app.sh
open dist/MacCleaner.app
```

Opcjonalny **ad-hoc podpis** (często łagodzi pierwsze ostrzeżenia Gatekeepera przy kopiowaniu `.app`):

```bash
codesign --force --deep --sign - dist/MacCleaner.app
```

**Testy:**

```bash
swift test
```

**Xcode:** *File → Open* → wybierz `Package.swift`, schemat **MacCleaner**, *Run*.

---

## Jak uruchomić build na **innym** komputerze Mac

### 1. Architektura procesora (Apple Silicon vs Intel)

`swift build` domyślnie buduje binarkę pod **CPU maszyny, na której kompilujesz**:

- Zbudowane na **M1/M2/M3…** → zwykle **arm64** — na Macu z **Intelem** ta sama binarka zwykle **nie zadziała**.
- Zbudowane na **Intel** → zwykle **x86_64** — na **Apple Silicon** często zadziała pod **Rosettą**, ale najpewniej jest mieć build **arm64**.

**Najprostsza i najpewniejsza metoda:** na drugim Macu zainstaluj **Xcode** lub **Command Line Tools**, sklonuj repozytorium i wykonaj ten sam build (`swift build -c release` lub `./scripts/build-release-app.sh`) — wtedy architektura zawsze będzie zgodna z maszyną docelową.

**Uniwersalna binarka (arm64 + x86_64)** — można ją złożyć z dwóch osobnych buildów i narzędzia `lipo` (wymaga zbudowania każdej architektury osobno, np. odpowiednimi celami w **Xcode** albo krzyżową kompilacją z pełnym SDK). To scenariusz zaawansowany; dla użytku własnego wystarczy build na każdej maszynie osobno.

### 2. Co skopiować na drugi Mac

Najprościej cały folder:

```text
dist/MacCleaner.app
```

(albo sam plik wykonywalny z `swift build -c release --show-bin-path`, jeśli nie potrzebujesz `.app`).

### 3. Gatekeeper i „nieznany deweloper”

macOS może zablokować aplikację pobraną z internetu lub skopiowaną z innej maszyny.

- **Klik prawym → Otwórz** przy pierwszym uruchomieniu, albo: *Ustawienia systemowe → Prywatność i bezpieczeństwo* i zezwól na uruchomienie.
- **Ad-hoc podpis** po skopiowaniu na drugi Mac (na **tym** Macu):

  ```bash
  codesign --force --deep --sign - /ścieżka/do/MacCleaner.app
  ```

- Do rozdawania wielu użytkownikom: **Apple Developer Program** + **notaryzacja** (`notarytool`) — wtedy macOS rzadziej pokazuje ostrzeżenia. To osobny proces poza tym README.

### 4. Zależności na drugim Macu

- **Sam Mac Cleaner (pliki):** nie wymaga Dockera. Nadal potrzebny jest **macOS 13+** zgodny z binarką.
- **Zakładka Docker:** na drugim komputerze musi być **Docker Desktop** (lub inny działający daemon + `docker` w PATH) oraz ewentualnie te same uprawnienia/automatyzacja co wyżej.

### 5. Ścieżka do `docker` w aplikacji GUI

Aplikacja szuka `docker` przez `env` z rozszerzonym `PATH` (m.in. Homebrew, `Docker.app`). Jeśli na drugim Macu CLI jest tylko w nietypowym miejscu, dodaj je do PATH w profilu powłoki **albo** zainstaluj Docker Desktop (standardowa lokalizacja).

---

## Ograniczenia i bezpieczeństwo

- Aplikacja **nie zastępuje** kopii zapasowej ani rozsądnego wyboru, co kasować. Część plików w `~/Library` i w Koszu jest chroniona przez system lub inne programy — wtedy operacja się nie powiedzie (z komunikatem).
- **Administrator** — używany wyłącznie do ścieżek z allowlist; i tak wymaga Twojego hasła.
- Skan „nieużywanych” obrazów Dockera jest **heurystyką opartą na kontenerach**; przed masowym usuwaniem obejrzyj listę.

---

## Licencja

Projekt jest na licencji **MIT** — zobacz plik [`LICENSE`](LICENSE). Krótko: możesz swobodnie używać, modyfikować i rozpowszechniać kod (także komercyjnie), pod warunkiem zachowania informacji o prawach autorskich i wyłączenia gwarancji.
