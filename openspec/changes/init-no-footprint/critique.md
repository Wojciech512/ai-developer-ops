# Critique: init-no-footprint

> Ten plik zawiera dwie krytyki. Poniżej jest aktualna, dotycząca celu **zero inicjalizacji**. Dalej, pod nagłówkiem o poprzednim celu, leży krytyka z 28 października, która dotyczyła celu **ukrycia śladu** — zachowana jako zapis historyczny, jej ustalenia nie są otwarte.

## Krytyka z 2026-11-30 — cel: zero inicjalizacji

Krytyk: Codex `gpt-6-astra`, `model_reasoning_effort=high`. Werdykt: **FAIL** — 6 blokerów w sekcji critical, 4 kolejne oznaczone BLOCKER w major, 4 WARN, 4 pytania otwarte.

### Drugi przebieg, 2026-11-30 — werdykt FAIL, 7 z 10 blokerów zamkniętych

Zamknięte: B1 (rozdzielenie produktu i procesu), B2 (przepisana delta guardrails), B4 (bootstrap magazynu), B5 (predykat powiązania), B6 (bezpieczna migracja), B8 (kontrakt raportu), B10 (przeniesienie bramki dokumentów). Zamknięte także W11, W13, W14 oraz ustalenia 15 i 17 i pytanie Q1.

Otwarte po drugim przebiegu i naprawione w trzeciej iteracji:

- **B3** — migracja objęła `ops-critique` tylko w zakresie wariantu; brakowało przeniesienia jego wejść i zapisu `critique.md`, a `proposal.md` nadal wyłączał agentów Codexa ze zakresu wbrew zadaniu 4.4. Naprawione: nowe zadanie 4.9, a sekcja Impact mówi wprost, że trzy pliki agentów wymagają zmiany, bo miejsce instalacji instrukcji to nie miejsce, w które instrukcja zapisuje.
- **B7** — `project-bootstrap` nadal wymagał blokowania wypchnięcia przy nieustalonej bramce, choć nowa delta guardrails uzależnia ochronę od ręcznej instalacji hooka. Naprawione: wymaganie dotyczy wyłącznie zakończenia tury agenta, a wypchnięcie ma własny scenariusz mówiący, że nie jest objęte gwarancją.
- **B9** — przekierowanie ścieżek nie zmieniało wymagań bazowych o `make docs` i `make check`. Naprawione: dwa bloki MODIFIED zamieniają cele w pliku budowania na krok renderu i kontrolę zgodności operujące na korzeniu artefaktów, plus scenariusz mówiący, że komenda kontrolna cudzego projektu tej kontroli nie obejmuje.
- **Nowy BLOCKER** — delta guardrails tylko dodawała wymagania, zostawiając bazowy scenariusz „Nowy projekt po inicjalizacji", który nakazuje dopisanie zakazu i uprawnień do nowego projektu. Naprawione blokiem MODIFIED: zakaz obowiązuje mechanicznie przez globalny hook, a treść do instrukcji projektu jest oferowana, nie zapisywana.
- **Ustalenie 18** — przypadkowy plik budowania bez celu kontrolnego nadal wymuszał nieustaloną bramkę. Naprawione: kolejność źródeł, a nie pierwszeństwo pliku budowania.
- **W12** — błędne twierdzenie o `git add -A` zostało w akapicie o alternatywach, a proposal obiecywał niemożność commitowania „nigdzie". Naprawione w obu miejscach: gwarancja pełna w cudzym repozytorium, częściowa w repozytorium narzędzia.
- **Ustalenie 16** — globalna asercja braku `.aidevops/` stała przed zadaniami, które te odwołania usuwają. Naprawione: przeniesiona do zadania 7.4.
- **Q2** — brak wspólnego sposobu ustalenia katalogu narzędzia dla obu harnessów. Naprawione: nowe zadanie 2.4 i zapis w kontekście projektu, że `~/.ai-developer-ops` wskazuje to samo drzewo dla obu.
- **Q3** — nierozstrzygnięte separatory, relacja nazwy warsztatu do identyfikatora zmiany i wznowienie archiwum. Naprawione w zadaniu 2.3.
- **Q4** — wynik wykrywania zostawiony implementatorowi. Naprawione: zadanie 3.1 wylicza siedem przypadków z określonym wynikiem.
- **WARN o kontroli serwerowej** — raport miał ją deklarować bez potwierdzenia. Naprawione: mówi o niej tylko, gdy stwierdził jej konfigurację.

### critical z pierwszego przebiegu

1. **BLOCKER — `specs/project-bootstrap/spec.md:27` i `:48`: zakaz zapisu obejmuje też właściwą pracę programistyczną.** Spec zabrania modyfikowania plików projektu i tworzenia commitów, a drugie wymaganie przenosi poza projekt „każdy plik wytworzony w trakcie pracy". Obejmuje to kod, testy i commit funkcjonalności, którym ma kończyć się proces. Trzeba rozdzielić instalację narzędzia i artefakty procesu od zamówionych zmian produktu — inaczej pełny proces i wymaganie zerowego śladu wykluczają się wzajemnie.

2. **BLOCKER — `specs/agent-guardrails/spec.md:7`: delta tej zmiany nadal realizuje stary cel.** Wymaga pliku bramki, celu `check`, programu `make`, sprawdzania instalacji i wypełniania celów przez init. Projekt korzystający wyłącznie z `pytest` spełnia nowy kontrakt i jednocześnie narusza ten spec. To aktualna sprzeczność normatywna, nie ustalenie historyczne.

3. **BLOCKER — `tasks.md:19`, `proposal.md:56`: migracja ścieżek nie obejmuje wszystkich producentów plików.** Krok w `ops-feature` nie zmienia agentów `worker`, `tester` i `reviewer`, które czytają i zapisują `openspec/changes/` względem projektu. `ops-ship` zapisuje tam `scope.txt` i treść PR, a `ops-feature` nadal nakazuje zapis ADR-ów, aktualizację `AGENTS.md` i commit dokumentacji. Wyłączenie `codex/agents/*.toml` z zakresu myli miejsce instalacji instrukcji z miejscem, w które instrukcja zapisuje.

4. **BLOCKER — `tasks.md:19`: bootstrap magazynu używa niewłaściwej operacji i błędnego korzenia.** Potwierdzone empirycznie: `store register` rejestruje **istniejący** magazyn, a `store setup` tworzy go i domyślnie robi `git init` plus commit (`--no-init-git` to wyłącza). Korzeń magazynu **zawiera** `openspec/` oraz `.openspec-store/store.yaml`, więc zarejestrowanie `data/openspec/` dałoby `data/openspec/openspec/`. Poprawnym korzeniem jest `data/`, co samo z siebie daje żądany `data/openspec/`.

5. **BLOCKER — `design.md:66`: zakres odmowy bramki nie ma implementowalnego predykatu.** Istnienie magazynu nie znaczy, że trwa aktywna zmiana: magazyn zostaje po archiwizacji, może zniknąć w trakcie, a dwa repozytoria mogą mieć tę samą nazwę katalogu. Rejestr wskazuje lokalizację, nie powiązanie z repozytorium. Usunięcie magazynu wyłączałoby bramkę, a kolizja nazw mogłaby uruchomić cudzą komendę.

6. **BLOCKER — `tasks.md:49`: zgoda na migrację nie zapewnia bezpieczeństwa ani odwracalności.** Zadanie 8.2 usuwa i commituje dane przed naprawą testów w 8.3, łamiąc wymóg zielonej bramki po każdym zadaniu. `openspec list` nie dowodzi zachowania głównych speców, archiwów, konfiguracji, ADR-ów ani niezacommitowanych dowodów. Potrzebna kolejność: przygotowanie konsumentów, kopia, porównanie manifestu i treści, walidacja, dopiero usunięcie źródła. Odbiór musi obejmować świeży klon bez prywatnego magazynu autora.

### major

7. **BLOCKER — `tasks.md:29`: `pre-push` traci mechanizm aktywacji.** Cztery globalne hooki pluginu są hookami harnessu, nie gitowym `pre-push`. Usunięcie kopiowania hooka i ustawienia `core.hooksPath` zostawia szablon, którego git nigdy nie uruchomi. `deny-push` nie zastępuje kontroli jakości przy pushu wykonywanym przez człowieka. Osobno: globalna instalacja agentów Codexa nie daje mu hooków Claude Code.

8. **BLOCKER — `specs/architecture-discovery/spec.md:7`: raport nie ma kontraktu wykonywalnego przez hook.** Brak ścieżki, schematu, jednoznacznego pola komendy, katalogu wykonania i obsługi uszkodzonego raportu. Nie wiadomo, jak człowiek podaje brakującą komendę ani kiedy raport traci ważność po zmianie gałęzi lub konfiguracji testów.

9. **BLOCKER — `specs/architecture-discovery/spec.md:49`: delta nie usuwa sprzecznych wymagań głównego specu.** `MODIFIED` obejmuje tylko wywoływanie rekonesansu, a główny spec nadal wymaga zapisu do `docs/`, `make docs`, kontroli przez `make check` i commitowania dokumentów. Synchronizacja zostawi sprzeczny kontrakt.

10. **BLOCKER — `tasks.md:39`: przeniesienie producenta dokumentów nie przenosi jego bramki.** `Makefile` nadal sprawdza literalne `docs/architecture.puml`, więc po przeniesieniu źródła `docs-fresh` przechodziłby bez sprawdzania czegokolwiek.

### WARN

11. Puste `git status --porcelain` nie mierzy celu: przepuszcza pliki ignorowane oraz zmiany `.git/config` i `.git/info/exclude`, i nie działa dla projektu z wcześniejszymi zmianami człowieka. Potrzebne porównanie stanu przed i po, z rozróżnieniem dozwolonej implementacji.
12. `.gitignore` nie daje gwarancji niemożności commitowania: nie blokuje `git add -f`, nie odśledza istniejących plików i nie obejmuje osobnego repozytorium utworzonego w środku. Odwrotnie, twierdzenie z `design.md:50`, że ignorowanie nie chroni przed `git add -A`, jest błędne dla plików nieśledzonych.
13. Test obecności reguły nie dowodzi przekierowania obcej instrukcji — potrzebny scenariusz przechodzący przez rzeczywistą delegację i powrót.
14. Identyfikator treści przestaje wiązać werdykt z planem: po wyprowadzeniu speców do ignorowanego magazynu identyfikator drzewa kodu nie zmieni się po zmianie wymagań.

### minor

15. `proposal.md:36` wyłącza to repozytorium z migracji i zachowuje jego `docs/`, a `design.md` i zadania nakazują migrację `docs/adr/` i `openspec/` — sprzeczność do rozstrzygnięcia.
16. Kolejność zadań uniemożliwia zieloną bramkę po każdym zadaniu: asercja braku `.aidevops/` stoi przed migracją odwołań w 3.3 i 5.2.
17. Dowód warunku wejścia jest za słaby: obecność `workflow-routing` w `openspec list --specs` nie dowodzi archiwizacji właściwej zmiany.
18. Scenariusz z przypadkowym `Makefile` wyklucza prawidłową bramkę: każe zostawić bramkę nieustaloną, nawet gdy projekt ma działające `npm test` albo `pytest`.

### pytania otwarte

- Przy kolizji nazw katalogów narzędzie odmawia pracy czy współdzieli dane?
- Który katalog jest „katalogiem narzędzia" przy równoczesnej instalacji pluginu Claude i skilli Codexa? Jak oba harnessy trafiają do tych samych danych?
- Czy nazwa funkcjonalności jest identyfikatorem zmiany OpenSpec? Co z nazwą `openspec`, separatorami ścieżek i wznowieniem zarchiwizowanej zmiany?
- Jaki jest oczekiwany wynik przy obu zmiennych harnessu, przy braku obu oraz przy kilku zdalnych wskazujących różne hostingi?

---

## Krytyka z 2026-10-28 — poprzedni cel: ukrycie śladu (zapis historyczny)

Krytyk: `codex exec -m gpt-6-astra -c model_reasoning_effort=high` (wariant `claude-codex`).
Werdykt krytyka: **FAIL**.

Uwaga krytyka o własnym `make check`: padł na ograniczeniu sandboxa tylko do odczytu
(`Operation not permitted: 'scripts/__pycache__/…'`), więc nie jest wynikiem walidacji
i nie jest podstawą żadnego zarzutu. Krytyk sam to odnotował.

---

## Weryfikacja zarzutów (uruchomienia, nie przyjęcie na wiarę)

Każdy BLOCKER sprawdzony osobno przed przyjęciem. Wyniki poniżej; pełne wyjścia
w `evidence.md`, sekcja „Faza critique".

### C1 — POTWIERDZONY, i szerszy niż opisano

`openspec init --tools claude,codex` tworzy **40 plików**, nie trzy:

```
$ openspec init --tools claude,codex --no-animation .
$ git status --porcelain
?? .agents/      -> 13 plików
?? .claude/      -> 24 pliki
?? openspec/     -> 3 pliki
```

Dowód A8 w `evidence.md` użył `--tools none` i dlatego pokazał tylko `openspec/`.
Lista wykluczeń w `tasks.md` 2.1 (`.claude/settings.json`, `.codex/config.toml`,
`.codex/agents/`) nie pokrywa ani `.agents/`, ani `.claude/commands/opsx/`.
Co więcej, Codex przeniósł katalog skilli z `.codex` do `.agents`
(`skillsDir: '.agents', legacySkillsDirs: ['.codex']`), więc wpisy dla `.codex`
są dodatkowo nieaktualne. **Twarde wymaganie nr 1 nie byłoby spełnione.**

### C2 — POTWIERDZONY, obie połowy

```
$ cd <linked worktree>; ls -la .git
-rw-r--r--  1 … 98 .git                     <- PLIK, nie katalog
$ test -e .git/info/exclude && echo exists || echo "DOES NOT EXIST"
DOES NOT EXIST
$ git rev-parse --git-common-dir
/private/var/…/tmp.PBYaim9iCm/.git           <- poprawna ścieżka
$ ls -a                                      # zawartość worktree
. .. .git README.md
.aidevops ABSENT
```

Dwa osobne błędy: zapis literalnie do `.git/info/exclude` padnie w podłączonym
worktree, a pliki ignorowane nie są do worktree kopiowane, więc `.aidevops/`
i `openspec/` tam nie istnieją. Krok 4 `ops-feature` każe implementować właśnie
w worktree. Dowód A4 pokazał tylko, że wykluczenia *obowiązują* w worktree —
bo wpis powstał z głównego drzewa. To za mało.

### C3 — POTWIERDZONY

Resolver z `design.md — D3` wybiera `.aidevops/docs`, gdy istnieje `.aidevops/`.
To repozytorium **ma** `.aidevops/` (`variant`, `host`, `templates/`), a jego
`Makefile` ma zachować `DOCS = docs`. `ops-discover` zapisałby do `.aidevops/docs`,
a bramka sprawdzała `docs/`. Sprzeczność z własnym Non-Goal „nie zmieniamy układu
tego repozytorium".

### C4 — POTWIERDZONY, i groźniejszy niż opisano

`$(MAKE)` nie dziedziczy `-f`. Z `Makefile` użytkownika w korzeniu rekurencja
**przejmuje jego cel**:

```
$ make -f .aidevops/Makefile target
outer ran, now recursing
INNER from PROJECT ROOT Makefile -- WRONG TARGET HIJACKED

$ rm Makefile; make -f .aidevops/Makefile target
make[1]: *** No rule to make target `inner'.  Stop.
```

Czyli: albo render pada, albo uruchamia przypadkowy cel z `Makefile` projektu.
Do tego montowanie Dockerowe `$$PWD/docs:/data` ma ścieżkę wpisaną na sztywno
i literalna zamiana `docs/` → `$(DOCS)/` go nie obejmie.

### C5 — POTWIERDZONY

`skills/ops-ship/SKILL.md:12` nakazuje commit `scope.txt`, `pr-body.md`
i `handoff.md`, które leżą w `openspec/changes/<id>/`, czyli w katalogu objętym
wykluczeniem. Wykonawca musiałby użyć `git add -f` i przywrócić ślad w historii.

Szerszy skutek, którego `proposal.md` nie nazwał: w projekcie użytkownika
recenzent PR/MR nie zobaczy artefaktów zmiany. Treść PR/MR owszem — `gh pr create
--body-file` czyta plik z dysku, więc działa — ale same specyfikacje i dowody
zostają lokalnie. To jest konsekwencja wybranego wariantu „tylko lokalnie",
a nie błąd, ale musi być powiedziana wprost.

### M5 — POTWIERDZONY

Niezakotwiczone wzorce ukrywają pliki użytkownika w podkatalogach:

```
$ printf 'AGENTS.md\nopenspec/\n' >> .git/info/exclude
$ touch packages/app/AGENTS.md vendor/sub/openspec/thing.md
$ git status --porcelain
[pusto]                                   <- pliki użytkownika zniknęły
$ git check-ignore -v packages/app/AGENTS.md
.git/info/exclude:7:AGENTS.md   packages/app/AGENTS.md
```

Forma zakotwiczona (`/AGENTS.md`) zachowuje się poprawnie — pokazuje `?? packages/`.
W monorepo wariant niezakotwiczony ukryłby cudze pliki. Realny błąd poprawności.

### M2 — POTWIERDZONY analizą kolejności

W `design.md — D4` gałąź „drzewo robocze czyste → exit 0" stoi **przed**
rozwiązaniem pliku bramki. Usunięcie ignorowanego `.aidevops/Makefile` nie brudzi
drzewa, więc bramka zwróci sukces mimo braku instalacji. To ten sam fail-open,
który zmiana ma likwidować, tylko przesunięty o jedną gałąź.

### M1, M3, M6, M7 — przyjęte bez osobnego eksperymentu

Wszystkie są sprawdzalne przez odczyt kodu i zgadzają się z nim.

---

## Surowe wyjście krytyka

## critical

1. **BLOCKER — Testowany jest `init.sh`, a gwarancja dotyczy całego `init`.** tasks.md:33 nie usuwa ze skilla uzupełniania istniejącego `AGENTS.md` ani tworzenia testów charakterystyki w projekcie bez testów. Pierwsze może zmienić śledzony plik użytkownika, drugie pozostawi nowe pliki poza wykluczeniami. Dochodzą artefakty integracji tworzone przez `openspec init/update`: dowód A8 używa `--tools none`, podczas gdy skill wybiera Claude/Codex. Lista wykluczeń nie obejmuje choćby `.claude/commands/opsx/`. Zielony smoke samego skryptu nie dowodzi wymagania. Potrzebny test pełnej inicjalizacji, również z istniejącym śledzonym `AGENTS.md` i projektem bez testów.

2. **BLOCKER — Lokalny stan nie przechodzi do worktree wymaganego przez proces.** design.md:11 uwzględnia współdzielenie wykluczeń, ale pomija brak kopiowania ignorowanych plików. Nowy worktree nie dostanie `.aidevops/`, planu w `openspec/` ani instrukcji. `stop-gate` uzna go za projekt poza zakresem, a względny `core.hooksPath` wskaże nieobecny hook. Ponowny `init` też nie jest rozwiązaniem opisanym przez plan: tasks.md:13 zapisuje literalnie `.git/info/exclude`, chociaż `.git` w linked worktree jest plikiem. Potrzebne są rozwiązywanie ścieżki przez Git oraz jawny model przenoszenia lub współdzielenia stanu, sprawdzony przebiegiem `init → proposal → worktree → bramka`.

3. **BLOCKER — Resolver dokumentacji łamie zadeklarowane wyłączenie tego repozytorium.** design.md:64 wybiera `.aidevops/docs` po samej obecności `.aidevops/`. Dokument w linii 87 potwierdza, że ten katalog już tutaj istnieje, podczas gdy lokalny Makefile ma zachować `DOCS=docs`. Rekonesans zapisze jedne dokumenty, a bramka sprawdzi inne. Ten sam problem dotyczy starszych instalacji nawet bez ponownego `init`. Potrzebny jest wspólny resolver rozróżniający układy, a nie dwa niezależne domysły.

4. **BLOCKER — Mechaniczna zmiana ścieżek pozostawia zepsute rekurencyjne `make`.** tasks.md:26 zachowuje wywołania `$(MAKE) -s docs-stamp`. Podproces nie odziedziczy wyboru pliku przez `-f`: poszuka Makefile w korzeniu. Bez niego render zakończy się błędem; z nim może uruchomić cel projektu. Dodatkowo literalna zamiana `docs/` pomija montowanie Dockerowe `$$PWD/docs:/data`. Trzeba zaplanować przekazywanie pliku bramki i katalogu dokumentacji oraz przetestować obie ścieżki renderowania w projekcie bez własnego Makefile i z kolidującym celem.

5. **BLOCKER — `ops-ship` przeczy lokalnemu modelowi specyfikacji.** proposal.md:17 wyklucza `openspec/`, ale skills/ops-ship/SKILL.md:12 nadal wymaga commitowania `scope.txt`, `pr-body.md` i `handoff.md`. Wykonawca musi albo złamać tę instrukcję, albo wymusić dodanie ignorowanych artefaktów i przywrócić ślad w historii. Plan nie zawiera zadania rozstrzygającego konflikt ani sposobu zachowania zakresu zmiany po usunięciu worktree.

## major

1. **WARN — Aktualizacja konsumentów Makefile jest niepełna.** tasks.md:28 zmienia w `ops-feature` tylko warunek commita. Pozostają stare `make check`, `make e2e`, `make docs` oraz zapis do `docs/adr/`. Stare wywołania mają też `ops-ship`, agenci `worker` i `tester`, a `scripts/format-file.sh` szuka wyłącznie Makefile w korzeniu. W nowym projekcie część procesu przestanie działać albo uruchomi przypadkowe cele użytkownika. Potrzebny jest kompletny wykaz konsumentów i zadania ich aktualizacji.

2. **WARN — „Czyste drzewo" nadal pozwala ominąć kontrolę uszkodzonej bramki.** design.md:77 zwraca sukces przed sprawdzeniem pliku i `make`. Usunięcie ignorowanej bramki nie brudzi drzewa. To przeczy bezwarunkowemu wymaganiu odmowy w specyfikacji. Trzeba rozdzielić kontrolę poprawności instalacji od decyzji o uruchomieniu testów oraz opisać wyjątki w specyfikacji. Macierz testów powinna obejmować czyste drzewo, błąd `git status`, brak `make` i konflikt dwóch Makefile.

3. **WARN — Instalator może wyłączyć istniejące hooki użytkownika.** tasks.md:14 bezwarunkowo nadpisuje `core.hooksPath`. Brak śladu w `git status` nie oznacza zachowania konfiguracji projektu. Istniejące hooki mogą przestać działać, a opisany rollback usuwa konfigurację zamiast odtworzyć poprzednią wartość. Potrzebna jest polityka kolizji i test instalacji przy istniejącym `core.hooksPath`.

4. **WARN — Obietnica ochrony bramki jest szersza niż zaplanowany mechanizm.** specs/agent-guardrails/spec.md:31 mówi o zablokowaniu edycji przez agenta. Zadanie 3.4 rozszerza wyłącznie skrypt podpięty do narzędzi edycji Claude; nie obejmuje zapisów przez Bash ani egzekwowania tej ochrony w wariancie Codex. Jednocześnie `init` musi edytować nowo chroniony Makefile, aby wypełnić cele. Trzeba określić granice gwarancji i autoryzowany przebieg konfiguracji, zamiast uznawać test wyrażenia regularnego za dowód ochrony.

5. **WARN — Wykluczenia ukrywają więcej niż artefakty instalatora.** tasks.md:13 używa niezakotwiczonych wzorców `AGENTS.md`, `openspec/`, `.aidevops/`. Mogą one ukryć również nowe pliki o tych nazwach w podprojektach. Całe `.codex/agents/` przeczy deklaracji wykluczania konkretnych plików. Nie ma również polityki dla negacji w istniejącym `.gitignore`, które mogą uniemożliwić uzyskanie czystego statusu. Potrzebne są wykluczenia ograniczone do własnych artefaktów oraz testy kolizji.

6. **WARN — Wskazywane użytkownikowi szablony CI nie odpowiadają nowemu układowi.** proposal.md:48 pozostawia je bez zmian, choć wykonują `make check`, a bramka ma zniknąć z korzenia i nie trafiać do klona. Samo ręczne skopiowanie szablonu nie zapewni CI. Potrzebna jest instrukcja dostarczenia bramki na runnerze. Ponadto raport może stwierdzić „init nie skonfigurował CI"; nie może bez sprawdzenia twierdzić, że w projekcie nie istnieje żadna kontrola serwerowa.

7. **WARN — Przebieg akceptacyjny 6.2 nie ma poprawnych warunków początkowych.** tasks.md:39 uruchamia `bash scripts/init.sh` w świeżym zewnętrznym repo, gdzie tego skryptu nie ma. Po samym `git init` nie istnieje commit `HEAD`, a `init.sh` nie wykonuje `openspec init`, więc nie przygotowuje deklarowanego sprawdzenia `openspec list`. Trzeba wskazać absolutną ścieżkę instalacji, przygotować repo z commitem oraz osobno sprawdzić repo bez pierwszego commita.

## minor

1. **NOTE — Podział zadań przeczy przyjętemu TDD.** tasks.md:3 wymaga zielonego `make check` po każdym zadaniu, ale 1.3 i 3.1 kończą się celowo czerwonymi testami jednostkowymi. Z kolei 2.2 łączy relokację, konfigurację hooków, usuwanie CI, raportowanie i przebudowę testów. Zadania powinny obejmować małe, kompletne cykle czerwony–zielony.

2. **NOTE — Część kryteriów sprawdza tekst zamiast zachowania.** tasks.md:27 proponuje `grep`, a 4.3 porównanie cytatów. To nie wykryje rozbieżności resolverów ani błędnego wywołania bramki. Sukces `stop-gate` w 3.2 również nie dowodzi wejścia w fallback — mógł nastąpić wcześniejszy powrót. Potrzebne są obserwowalne znaczniki wykonania i scenariusze zachowania.

3. **NOTE — Zakaz czytania Makefile jest nadmierny i koliduje z rekonesansem.** specs/architecture-discovery/spec.md:78 zabrania nawet odczytu Makefile projektu. Tymczasem może on być jedynym źródłem komend testowania i budowania. Wymaganie powinno chronić przed modyfikacją, nie przed analizą.

## open questions

- Czy „nowy projekt" oznacza pusty Git, czy istniejący projekt pierwszy raz instalujący narzędzie? Drugie znaczenie wymaga obsługi własnego `AGENTS.md`, konfiguracji harnessów, hooków i OpenSpec.
- Czy gwarancja dotyczy wyłącznie zakończonej inicjalizacji, czy również awarii w połowie? Plan nie określa stanu po nieudanym zapisie wykluczeń lub konfiguracji hooków.
- Jak rozstrzygać częściowo śledzoną dokumentację? Warunek „objęta ignorowaniem" nie rozstrzyga, czy plik jest już śledzony; reguły commita potrzebują sprawdzenia każdego artefaktu.
- Jak recenzent PR/MR otrzyma specyfikację i pełne dowody, skoro szablony nadal odsyłają do lokalnego, niewersjonowanego `openspec/`?
