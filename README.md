# Mac Cleaner

Natywna aplikacja **macOS** (Swift / SwiftUI) do przeglądania kandydatów na zwolnienie miejsca na dysku oraz pomocniczego czyszczenia **plików lokalnych** i **obrazów Docker**. Działa w dwóch zakładkach: **Pliki** i **Docker**.

**Wymagania systemowe:** macOS **13** (Ventura) lub nowszy, zainstalowane narzędzia **Swift** (np. z Xcode Command Line Tools lub Xcode).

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

- Pełniejszy dostęp do `~/Library` często wymaga **Pełnego dostępu do dysku** (*System Settings → Privacy & Security → Full Disk Access*).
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

- **Klik prawym → Otwórz** przy pierwszym uruchomieniu, albo: *System Settings → Privacy & Security* i zezwól na uruchomienie.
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
