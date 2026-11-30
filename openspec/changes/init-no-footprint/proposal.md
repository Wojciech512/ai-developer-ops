# Proposal

## Why

Cel narzędzia jest taki, żeby proces był zestawem umiejętności dostępnych globalnie, a nie czymś, co trzeba zainstalować w każdym repozytorium. Dziś jest odwrotnie: `init` kopiuje dziewięć plików w sześć miejsc cudzego drzewa, dopisuje do śledzonego `.gitignore` i każe zacommitować `chore: ai-developer-ops init`. Projekt po inicjalizacji ma brudny `git status` i commit, o który nikt nie prosił — a każdy nowy feature powiększa tę powierzchnię. Ostatnia zmiana dołożyła trzy artefakty do instalacji, nie zabierając żadnego.

Pierwotna wersja tej zmiany próbowała ukryć ślad: przenieść pliki do `.aidevops/` i dopisać je do `.git/info/exclude`. To redukcja śladu, nie jego usunięcie — pliki nadal lądują w projekcie, nadal trzeba je odświeżać, a projekt nadal wymaga inicjalizacji. Zmieniamy cel: **nic nie wchodzi do projektu, bo nic nie musi**.

Rozpoznanie pokazuje, że droga jest krótsza, niż wygląda. Trzy z czterech warstw są już globalne:

- **Hooki** — wszystkie cztery (`protect-paths`, `deny-push`, `format-file`, `stop-gate`) są zarejestrowane w `hooks/hooks.json` na poziomie pluginu i odwołują się do `${CLAUDE_PLUGIN_ROOT}`. Działają w każdym projekcie na maszynie, także takim, który nigdy nie widział `init`.
- **Skille** — plugin Claude Code plus paczka `SKILL.md` czytana przez Codexa, obie z katalogu instalacji.
- **Agenci Codexa** — `~/.codex/agents/` zawiera już wszystkich pięciu (`worker`, `reviewer`, `tester`, `explorer`, `docs_researcher`), kładzie ich `install.sh` raz na maszynę. Kopie w `.codex/agents/` tworzone przez `init` są redundantne.

Zostaje czwarta warstwa: dwie wartości stanu i kilka plików, które skille czytają z projektu. To jest cały zakres tej zmiany.

## What Changes

- **BREAKING**: `init` przestaje być instalatorem i znika jako obowiązkowy krok. Jedyną instalacją pozostaje `scripts/install.sh` raz na maszynę. Skill `init` zostaje, ale wyłącznie jako rozpoznanie i raport: mówi, co wykrył, co projekt już ma i czego świadomie nie zapewnia — bez zapisu czegokolwiek.
- **BREAKING**: wariant i host przestają być czytane z `.aidevops/variant` i `.aidevops/host`, a są **wykrywane w czasie działania**: wariant z tego, który harness wykonuje skill, host z adresu zdalnego (`git remote get-url`). Katalog `.aidevops/` przestaje być potrzebny.
- **BREAKING**: bramką jakości przestaje być `Makefile` kopiowany do projektu. Bramką staje się **własna komenda projektu**, ustalana przez `ops-discover` (`npm test`, `pytest`, `cargo test`, cel w istniejącym `Makefile`). `stop-gate` i `pre-push` MUST odmówić, gdy komendy nie da się ustalić — niemożność oceny nie jest zgodą.
- **BREAKING**: szablony `handoff.md` i `evidence.md` są czytane z katalogu pluginu, nie z kopii w projekcie. `ops-feature` tworzy z nich pliki wprost w katalogu zmiany.
- `AGENTS.md` przestaje być plikiem instalowanym i staje się treścią opcjonalną. Reguły mechaniczne niosą globalne hooki; reguły instrukcyjne (TDD, test odtwarzający przy bugu, dowody zamiast deklaracji) obowiązują wewnątrz skilli niezależnie od plików projektu. Skill `init` podaje treść do wklejenia dla człowieka, który chce mieć te reguły wiążące także poza skillami, i mówi wprost, co traci, jeśli jej nie doda.
- `init` przestaje zarządzać CI oraz szablonami PR/MR. Serwer czyta je wyłącznie z treści repozytorium, więc ich ukrycie byłoby udawaniem bramki. Szablony zostają w `templates/` jako materiał, a raport wskazuje je jako świadomy krok ręczny człowieka.
- `.claude/settings.json` przestaje być instalowane: wpis odmowy dla `git push` dubluje globalny hook `deny-push`, który i tak działa w każdym projekcie.
- **BREAKING**: w projekcie docelowym nie powstaje **nic**, także katalog specyfikacji. Wszystkie artefakty pracy żyją pod stałym korzeniem w katalogu narzędzia: `<katalog narzędzia>/.tmp/<nazwa-projektu>/data/`. `.tmp/` jest w `.gitignore` narzędziownika. W cudzym repozytorium gwarancja jest pełna, bo artefaktu tam nie ma; w repozytorium narzędzia jest częściowa — ignorowanie wyłącza ze zwykłego dodawania do indeksu, ale nie z `git add -f`.
- Układ pod tym korzeniem jest dwuczęściowy. `data/openspec/` to magazyn OpenSpec, jeden na projekt, zarejestrowany mechanizmem `openspec store` i adresowany `--store <id>` przy każdej komendzie — dzięki temu `validate`, `status` i `archive` działają w pełni, a resolucja w górę drzewa nie potrzebuje katalogu w repozytorium. `data/<nazwa-funkcjonalności>/` to warsztat jednej rzeczy: plany, diagramy, notatki.
- **Nazwą projektu jest nazwa katalogu repozytorium**, czyli ostatni segment ścieżki korzenia gita.
- **BREAKING**: ten korzeń obowiązuje **wszystkie** instrukcje, nie tylko nasze. Pliki, które `superpowers:writing-plans` zapisuje domyślnie do drzewa projektu, trafiają do warsztatu funkcjonalności. To samo dotyczy każdej innej instrukcji wytwarzającej plik pomocniczy.
- Artefakty są z założenia tymczasowe: żaden nie leży w cudzym repozytorium, więc nie może do niego trafić. Przeniesienie czegokolwiek do projektu pozostaje ręcznym aktem człowieka, którego narzędzie nie wykonuje i o który nie prosi.
- **BREAKING**: `skills/init/SKILL.md` przestaje kazać commitować i przestaje kopiować. Kończy się raportem.
- **BREAKING**: gitowy `pre-push` przestaje być obietnicą. Jego instalacja wymaga pliku hooka albo wpisu w konfiguracji repozytorium, czyli śladu; zostaje jako opcja, której komendę raport podaje człowiekowi. Bramka agenta pozostaje mechaniczna przez globalny hook kończący turę, ale ten nie chroni wypchnięcia wykonywanego przez człowieka i dokumentacja tego nie udaje.
- Zamówiona zmiana produktu — kod, testy, dokumentacja projektu i jej commit — powstaje w projekcie, bo jest celem pracy. Poza projekt idą wyłącznie artefakty narzędzia i procesu. Bez tego rozróżnienia zerowy ślad i pełny proces wykluczałyby się wzajemnie.

### Co zostaje poza zakresem

- Migracja projektów zainicjalizowanych po staremu. Pliki już śledzone zostają śledzone; usunięcie ich jest decyzją człowieka, a nie skutkiem ubocznym narzędzia. Raport `init` nazywa je i mówi, że są zbędne.
- To repozytorium jest dzielone, nie wyłączone: `openspec/` i `docs/adr/` są artefaktami procesu i idą do korzenia, a `README.md`, `AGENTS.md`, `templates/`, `skills/`, `scripts/`, `docs/ARCHITECTURE.md` i CI zostają śledzone, bo są jego produktem. Migracja ma własną sekwencję z zatrzymaniem po zgodę.
- Przeniesienie dokumentów architektury do `.aidevops/docs/` oraz cała strategia `.git/info/exclude` — oba były środkiem do ukrycia śladu w projekcie, a ślad przestaje w nim powstawać w ogóle.
- `protect-paths.sh` przepuszczający edycję przy braku `jq`. Realny fail-open, ale inna bramka i inna zmiana.

## Capabilities

### Modified Capabilities

- `project-bootstrap`: capability istnieje dziś wyłącznie w tej zmianie i opisuje inicjalizację, która nie zostawia śladu widzianego przez gita — czyli instalację do ukrycia. Po zmianie celu opisuje coś innego: brak instalacji i rozstrzyganie wszystkiego w czasie działania. Wszystkie piętnaście wymagań o wykluczeniach, idempotencji wpisów i nienadpisywaniu kopii przestaje mieć przedmiot i jest zastępowane wymaganiami o wykrywaniu, odmowie przy niemożności oceny i uczciwym raporcie.
- `architecture-discovery`: `ops-discover` zyskuje obowiązek podania komendy bramki jakości w formie, z której korzystają `stop-gate` i `pre-push`. Dotąd raport służył do wypełnienia celów `Makefile`; teraz jest jedynym źródłem tej komendy. Dokumenty architektury powstają w store poza projektem, nie w `docs/` projektu ani w `.aidevops/docs/`.
- `agent-guardrails`: wymaganie o odmowie przy niemożności oceny obejmuje bramkę jakości, nie tylko operacje zdalne. Brak ustalonej komendy testów MUST blokować zakończenie tury i wypchnięcie, zamiast przechodzić.

## Impact

Skrypty: `scripts/init.sh` (traci kopiowanie i wpisy, zostaje rozpoznanie), `scripts/stop-gate.sh` i `templates/pre-push` (komenda z rozpoznania, odmowa przy jej braku), `scripts/detect.sh` (wykrywanie wariantu i hosta bez plików stanu), `scripts/install.sh` (jedyny instalator).

Skille: `skills/init/SKILL.md` (raport zamiast instalacji), `skills/ops-review/SKILL.md` i `skills/ops-ship/SKILL.md` (host i wariant z wykrycia, nie z `.aidevops/`), `skills/ops-feature/SKILL.md` (szablony z katalogu pluginu), `skills/ops-critique/SKILL.md` i `skills/ops-execute/SKILL.md` (wariant z wykrycia), `skills/ops-discover/SKILL.md` (komenda bramki w raporcie).

Testy: `tests/test_init.py` i `tests/test_detect.py` opierają się dziś na plikach `.aidevops/variant` i `.aidevops/host` oraz na obecności skopiowanych plików — wymagają przepisania na wykrywanie. `tests/test_hooks.py` dochodzi przypadek odmowy przy nieustalonej komendzie. `tests/e2e_smoke.sh` zmienia asercję z „pliki powstały" na **`git status --porcelain` pusty po pełnym przebiegu**, bo to jest teraz wymaganie.

Agenci Codexa: `codex/agents/{worker,tester,reviewer}.toml` **wymagają zmiany**, bo czytają i zapisują `openspec/changes/` względem projektu. To, że `install.sh` kładzie ich raz na maszynę, dotyczy miejsca instalacji instrukcji, nie miejsca, w które instrukcja zapisuje — pomieszanie tych dwóch rzeczy było błędem pierwszej wersji planu. Zmiany nie wymagają: `hooks/hooks.json` (już globalny) i `.claude-plugin/plugin.json` (nie wymienia skilli).
