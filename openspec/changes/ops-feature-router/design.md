# Design

## Context

Motywacja: `proposal.md` — Why. Wymagania: `specs/workflow-routing/spec.md` oraz delty do `agent-guardrails` i `architecture-discovery`. Ustalenia krytyki: `critique.md`.

Stan obecny, który kształtuje podejście:

- `skills/ops-feature/SKILL.md` to 16 linii ponumerowanych kroków w trybie rozkazującym. Krok 4 wymienia worktree, `subagent-driven-development` i TDD bez alternatywy.
- `skills/ops-ship/SKILL.md` otwiera się zdaniem o warunkach wstępnych: `make check` zielone, review A i B z zerem BLOCKER, spec PASS, inaczej stop. Pominięcie review daje brak sekcji w `evidence.md`, co dziś jest nieodróżnialne od review niezaliczonego.
- `skills/ops-review/SKILL.md` już niesie wzorzec selektywności: flagi `--no-spec`, `--no-security`, `--no-cross` wyłączają etapy, a etap poprawności wykonuje się zawsze.
- Bramki mechaniczne w repo są dwie poza zakazem operacji zdalnych: `scripts/stop-gate.sh` blokuje zakończenie tury przy czerwonym `make check` (exit 2), a hook `pre-push` działa po stronie gita. Ta zmiana nie dodaje ani nie modyfikuje żadnej z nich — router jest instrukcją, nie bramką.
- `tests/test_render_arch.py`, klasa `Integrations`, czyta pliki skilli jako tekst i asertuje obecność oraz nieobecność ciągów. Dla `ops-feature` wymaga `ops-discover --refresh --scope`, `scope.txt`, `YYYY-MM-DD`, `docs(architecture): refresh after`, `working tree is clean` i zabrania `merge-base`.
- `tests/e2e_smoke.sh` sprawdza instalację, idempotencję (`kept    AGENTS.md`) i obecność zakazu pushowania w `AGENTS.md`, czyli ma już wzorzec asercji na treść instrukcji. Nie sprawdza szablonów PR/MR ani przebiegu dla hosta gitlab.
- `templates/` jest źródłem prawdy; `AGENTS.md`, `Makefile`, CI i hook w korzeniu to kopie z `init.sh`. `init.sh` zachowuje istniejące pliki użytkownika (`cp_if_absent`), więc starszy projekt zostaje ze starą instrukcją i starym szablonem.
- `.claude-plugin/plugin.json` nie wymienia skilli — katalog `skills/` jest skanowany, więc nowy skill nie wymaga rejestracji.
- `handoff.md` to płaska lista `klucz: wartość`. `codex/config.snippet.toml` zawiera tylko model i ustawienia agentów — nie mapuje nazw skilli.

## Goals / Non-Goals

**Goals:**

- Rozdzielić decyzję „jaki etap" od decyzji „w jakim trybie", tak by druga należała do człowieka na każdym etapie.
- Uczynić stan każdego etapu jawnym, żeby „nie uruchomiono" nigdy nie wyglądało jak „zaliczono".
- Zachować jedno źródło `SKILL.md` obsługujące Claude Code i Codexa.
- Utrzymać zielone `make check` bez przepisywania istniejących asercji na `ops-feature`.
- Sprawić, by świadome pominięcie etapu było tanie w wykonaniu i drogie w ukryciu.

**Non-Goals:**

- Progi zależne od rozmiaru zmiany. Decyzja należy do człowieka na przystanku, nie do heurystyki liczącej linie.
- Nowe bramki mechaniczne i zmiana istniejących, w tym `scripts/stop-gate.sh` i hooka `pre-push`.
- Dokładanie trybów wykonania ponad ustalone cztery.
- Automatyczna migracja instrukcji i szablonów w starszych projektach. Skille wykrywają i zgłaszają; nadpisania nie wykonują.

## Decisions

### Router zostaje w `ops-feature`, wybór trybu wykonania wychodzi do `ops-execute`

Menu czterech trybów implementacji, każdy z własną przesłanką i kosztem, nie zmieści się w etapie 4 bez rozdęcia pliku, a jest potrzebne również poza procesem zmiany — przy fiksie buga po `systematic-debugging` stoi dokładnie ta sama decyzja.

Rozważane alternatywy. *Wszystko w jednym `SKILL.md`*: najprostsze, bez nowych wzorców, ale menu nie da się użyć poza `ops-feature`, a plik rośnie do ~70 linii. *Cienki router plus `references/stage-N.md`*: krótki plik główny, lecz żaden skill w tym repo nie korzysta dziś z doczytywania plików pomocniczych, a standard `SKILL.md` czytany przez Codexa nie gwarantuje ich wczytania — ścieżka Codexa po cichu straciłaby menu, co uderza w zasadę „jedno repo, jedno źródło". Odrzucone na rzecz osobnego skilla, który obie ścieżki wywołują tak samo.

**Kontrakt między routerem a `ops-execute`.** Właścicielem pytania o tryb jest wyłącznie `ops-execute`; router nie pyta o tryb i nie powtarza wyboru. Router przekazuje mu sterowanie na etapie implementacji bez wymagania od człowieka osobnej komendy, podając identyfikator zmiany. `ops-execute` wywołany samodzielnie nie ma pliku planu, więc przyjmuje zadanie z polecenia człowieka i opiera rekomendację na jego opisie. `disable-model-invocation: true` dotyczy wywołania przez dopasowanie modelu, nie przekazania sterowania z innego skilla — przestrzeń skilli jest zatłoczona, a skill zatrzymujący pracę pytaniem nie powinien włączać się sam.

**Macierz wejść `ops-execute`.** Z katalogiem zmiany: rekomendacja z `tasks.md`, dostępne wszystkie cztery tryby. Bez katalogu zmiany: zadanie z polecenia człowieka, tryby `executing-plans` i ręczny dostępne zawsze, tryb z izolowanym kontekstem na zadanie tylko gdy harness ma subagentów, tryb Codexa tylko w wariancie z Codexem. Tryb niedostępny jest nazwany jako niedostępny, nigdy cicho podmieniony.

**Nazwa skilla apply w Codeksie wymaga weryfikacji.** `codex/config.snippet.toml` nie mapuje nazw, a lokalnie zainstalowany skill Claude nosi nazwę `openspec-apply-change` z komendą `/opsx:apply`. Dotychczasowy `ops-feature` wpisuje `$openspec-apply`, co jest założeniem, nie faktem potwierdzonym w repo. Zadanie implementacyjne weryfikuje rzeczywistą nazwę przed wpisaniem jej do `ops-execute`; do tego czasu plik odwołuje się do „skilla apply OpenSpec dostępnego w harnessie" i nazywa agenta `worker`, który jest w repo zdefiniowany.

### Stan etapu zamiast obecności sekcji

Warunki wstępne `ops-ship` nie mogą opierać się na obecności sekcji w `evidence.md` ani na samym braku BLOCKER-a: przebieg, w którym review nigdy nie wystartował, spełnia oba te testy. Etap ma więc jeden z czterech stanów — zaliczony z aktualnym dowodem, niezaliczony, pominięty z powodem, nieznany — a wydanie przechodzi tylko wtedy, gdy każdy wymagany etap jest zaliczony albo pominięty.

**Aktualność werdyktu.** Werdykt jest ważny dla treści, na której powstał, więc `evidence.md` zapisuje przy nim identyfikator tej treści, a `ops-ship` sprowadza każdą kontrolę do jednego porównania identyfikatorów drzewa git. Dla pracy lokalnej, czyli zwykłego przypadku wewnątrz zmiany, to `tree:` wyliczone przez `git read-tree HEAD` plus `git add -A` plus `git write-tree` w jednorazowym indeksie (`GIT_INDEX_FILE`), z wyłączeniem `openspec/changes/<id>/`. Nic w prawdziwym indeksie ani w drzewie roboczym się nie rusza, a wynik obejmuje bazę, modyfikacje i pliki nieśledzone. Dla PR/MR, gałęzi lub zakresu to `rev:` celu, które ship rozwiązuje przez `<sha>^{tree}` przed porównaniem.

Ta konstrukcja powstała po trzech przebiegach review B, które zabiły dwa wcześniejsze pomysły. `sha: HEAD` nie działa, bo wszystko, co jest recenzowane wewnątrz zmiany, jest jeszcze niezacommitowane, więc HEAD nie identyfikuje ani recenzowanej treści, ani różnicy wobec niej — porównanie z HEAD uznawałoby każdy werdykt za nieaktualny i zakleszczałoby wydanie. Odcisk z `git diff HEAD` też nie działa, bo identyfikuje różnicę, nie treść: po recenzji niezacommitowanej zmiany w jednym pliku można zacommitować inny, a odcisk pozostanie ten sam, choć wydawany kod się zmienił. Porównywanie `rev` z aktualnym headem tego samego PR-a również nie wystarcza, bo lokalne commity ponad nim nie zmieniają heada — dlatego `rev` jest rozwiązywane do drzewa i porównywane z drzewem wydania. Wyłączenie katalogu zmiany jest konieczne, bo własne pliki procesu zmieniają się po każdym etapie. Konsekwencja przyjęta świadomie: poprawka kodu po review wymusza ponowne review, co jest pożądane.

Algorytm jest wykonywany w testach, nie tylko opisany: klasa `ContentIdentity` zakłada tymczasowe repozytorium, uruchamia udokumentowaną komendę i sprawdza m.in. ten kontrprzykład z zacommitowaniem niepowiązanego pliku, wyłączenie churnu procesu, zaliczanie plików nieśledzonych oraz rozwiązywanie `rev` do drzewa. Regułę decyzji wydania koduje klasa `ReleaseDecision`.

**Pominięcie nie wymazuje ustalenia.** Wpis `skipped` dla etapu, który zostawił nierozwiązany BLOCKER, nie zmienia jego stanu na pominięty — stan pozostaje niezaliczony. Bez tej reguły pominięcie byłoby mechanizmem ukrywania znalezionych defektów, czyli dokładnym przeciwieństwem celu zmiany.

### Trzy etapy niepomijalne

`proposal` tworzy katalog zmiany oraz `handoff.md` i `tasks.md` — bez nich nie istnieje miejsce, w którym zapisuje się pominięcie, więc „pominięcie proposal" jest sprzeczne samo w sobie. `ship` produkuje `scope.txt` i raport odstępstw, od których zależą etapy po nim. Zielona bramka `make check` jest i tak wymuszana przez `scripts/stop-gate.sh`, więc obietnica jej pomijalności byłaby pusta. Pozostałe etapy — `critique`, `plan`, `implement`, `verify`, `review`, `archive-refresh` — są pomijalne.

Identyfikatory etapów są stałym katalogiem, bo zapis pominięcia i raport wskazują etap nazwą; nazwa spoza katalogu jest traktowana jako brak zapisu, czyli stan nieznany. Podetapy review zapisują się jako `review/<podetap>` i rejestruje je ten, kto review uruchamia — także przy wywołaniu samodzielnym, poza prowadzeniem zmiany.

### Decyzja o odświeżeniu architektury zapada przed wydaniem

Etap `archive-refresh` wykonuje się po scaleniu, ale raport odstępstw powstaje przed nim, w `pr-body.md`. Gdyby decyzja zapadała w swojej naturalnej kolejności, lista pominięć byłaby niekompletna dokładnie w chwili, w której człowiek ją czyta. `ops-ship` pyta więc o ten etap, jeśli decyzja jeszcze nie zapadła, i zapisuje ją razem z pozostałymi. Osobny przypadek to brak `scope.txt`: odświeżenie jest wtedy niewykonalne, a nie pominięte przez człowieka — rozróżnienie jest konieczne, bo agentowi nie wolno pomijać etapów z własnej inicjatywy.

### Zwięzłość w `AGENTS.md`, forma pytania w każdym skillu

Reguła ma dwa adresaty, więc mieszka w dwóch miejscach. Zasada ogólna — prowadź wynikiem, pomiń to, co nie zmienia decyzji — idzie do `templates/AGENTS.md` i odświeżonej kopii w korzeniu, bo dotyczy każdej wypowiedzi agenta, nie tylko tej wewnątrz skilla. Konkretna forma — przystanek podaje gotowe warianty, nie prozę — idzie do każdego z siedmiu skilli `ops-*`, bo tylko tam istnieje moment decyzji i tylko tam da się to sprawdzić testem.

Warianty podaje natywny mechanizm wyboru harnessu; użytkownik potwierdził, że Codex również potrafi już klikalną listę, więc oba harnessy zachowują się tak samo i jedno źródło zostaje jednym źródłem. Anulowanie listy bez wyboru zostawia etap nierozpoczęty i w stanie nieznanym — agent nie wybiera rekomendacji za człowieka.

Rozważana alternatywa: trzymać regułę wyłącznie w `AGENTS.md`. Odrzucona, bo żaden test nie pilnowałby wtedy, że skille faktycznie podają warianty.

### Definition of Done dostaje klauzulę wyjątku

`AGENTS.md` wymaga dziś w DoD review bez BLOCKER-a, zgodności specu i przygotowanej treści PR/MR, a linia procesu nakazuje start od `/opsx:propose`. Router jednocześnie pozwala pominąć review i weryfikację, więc bez zmiany instrukcji plugin kłamałby o własnym procesie. Punkty DoD dostają klauzulę: punkt spełnia także etap pominięty z zapisanym powodem. Nakaz startu od proposal zostaje bez zmian, bo `proposal` jest etapem niepomijalnym. Koszt: DoD staje się warunkowy w każdym projekcie po `init` — przyjęty świadomie, bo instrukcja sprzeczna z zachowaniem skilli jest gorsza niż instrukcja warunkowa.

### Starsze projekty: wykrywaj i zgłaszaj, nie nadpisuj

`init.sh` nie nadpisuje istniejących `AGENTS.md` ani szablonów PR/MR, więc projekt zainicjalizowany wcześniej będzie miał starą instrukcję i szablon bez linii o odstępstwach. Skille sprawdzają obecność nowych elementów i zgłaszają człowiekowi, co wymaga odświeżenia; raport odstępstw dopisują mimo braku placeholdera. Automatycznego nadpisania nie ma, bo `cp_if_absent` nigdy nie rusza plików użytkownika i ta zasada zostaje.

### Testy: ciągi zachowane, scenariusze zamiast samych słów kluczowych

Etap 8 zostaje w pliku z całą dotychczasową treścią o `scope.txt`, `YYYY-MM-DD` i commicie odświeżenia, więc trzy istniejące testy przechodzą bez zmian, a zakaz `merge-base` dalej obowiązuje.

Testy obecności słów kluczowych są konieczne, ale niewystarczające — instrukcja jest tutaj produktem, więc obok nich powstają przypadki `wejście → oczekiwana decyzja → oczekiwane artefakty` dla stanów negatywnych: etap nieznany blokuje wydanie, pominięcie po BLOCKER-ze nie zmienia stanu, werdykt po zmianie kodu jest nieaktualny, nazwa etapu spoza katalogu to brak zapisu. Każdy z nich jest sprawdzalny na plikach `handoff.md` i `evidence.md` przygotowanych w teście, bez uruchamiania harnessu. `tests/e2e_smoke.sh` dostaje asercje na pole `skipped`, linię odstępstw w szablonie PR i regułę zwięzłości, oraz przebieg dla hosta gitlab, bo zmieniany jest również szablon MR.

## Risks / Trade-offs

- Pominięcie staje się domyślną ścieżką i proces degeneruje do „propose plus commit" → skill MUST NOT sam proponować pominięcia, każde wymaga powodu, trzy etapy są niepomijalne, a lista trafia do treści PR/MR pod oczy człowieka w momencie mergowania.
- Przystanek na każdym etapie czyni skill gadatliwym i wraca ten sam problem w innej formie → rekomendacja jest jednoliniowa z przesłanką ze stanu zmiany, a jedno kliknięcie uruchamia etap bez dalszych pytań.
- Reguła aktualności werdyktu unieważnia review po każdej poprawce i zniechęca do poprawiania → z porównania wyłączony jest katalog zmiany, więc churn plików procesu nie unieważnia nic; unieważnia wyłącznie zmiana kodu, co jest pożądane.
- Reguła podpowiadania opcji powtórzona w siedmiu plikach `SKILL.md` rozjedzie się przy pierwszej edycji → jeden test iterujący po `skills/*/SKILL.md` asertuje jej obecność w każdym; dodanie ósmego skilla bez reguły zapala ten sam test.
- Reguła zwięzłości jest miękka i niemierzalna testem → spec nie mierzy długości, a wiąże objętość z liczbą ustaleń; test sprawdza obecność reguły w instrukcji, bo jakość pojedynczej wypowiedzi należy do review, nie do bramki.
- Zmiana `templates/AGENTS.md` dotyka każdego przyszłego projektu po `init` → wypada jedno zdanie, dochodzą dwa (zwięzłość, klauzula DoD); budżetu pliku pilnuje istniejący test, więc zmiana musi się w nim zmieścić.
- Nazwa skilla apply w Codeksie jest założeniem → osobne zadanie weryfikuje ją przed wpisaniem; do tego czasu `ops-execute` opisuje go rolą, nie nazwą własną.

## Migration Plan

Zmiany w toku z `handoff.md` bez pola `skipped` są czytane jako `none`, a brak `sha:` przy werdykcie w `evidence.md` czyni ten werdykt nieznanym, nie nieaktualnym — bez tego pierwsza zmiana po wdrożeniu nie dałaby się wydać. Zarchiwizowane zmiany pozostają nietknięte. Starsze projekty zachowują swoje instrukcje i szablony; skille zgłaszają potrzebę odświeżenia. Wycofanie: `ops-feature` i `ops-ship` wracają do poprzedniej treści, `skills/ops-execute/` jest usuwany, linie `AGENTS.md` przywracane — brak stanu trwałego poza plikami tekstowymi, więc rollback to revert commita.
