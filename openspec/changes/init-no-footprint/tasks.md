# Tasks

Każde zadanie zawiera własny test i własną implementację, bo bramka musi być zielona na koniec zadania. Kolejność jest zależnościowa: asercje globalne („nigdzie nie ma X") stoją po zadaniach, które X usuwają.

## 1. Warunek wejścia

- [x] 1.1 Potwierdź, że `ops-feature-router` jest naprawdę scalony i zarchiwizowany: katalog `openspec/changes/archive/<data>-ops-feature-router/` istnieje, `openspec/specs/workflow-routing/spec.md` zawiera wymaganie o katalogu identyfikatorów etapów, a commit scalenia jest w historii gałęzi domyślnej. Weryfikacja: trzy wyniki w `evidence.md`. Sama obecność capability w `openspec list --specs` nie wystarcza — spec mógł zostać zsynchronizowany wcześniej.
- [x] 1.2 Przepisz `docs/adr/0002-init-bez-sladu-w-repozytorium.md`: jego teza („`init` jest instalatorem, nie kontrybutorem") jest unieważniona, bo `init` przestaje instalować cokolwiek. Zachowaj kontekst i ustalenia empiryczne, zmień decyzję na brak instalacji i korzeń artefaktów. `docs/adr/0003` zostaje bez zmian. Weryfikacja: ADR 0002 nie twierdzi, że narzędzie instaluje cokolwiek w projekcie.
- [x] 1.3 Usuń martwą zmianę `openspec-extras` (katalog `specs/` bez proposala i bez zadań). Weryfikacja: `openspec list` jej nie pokazuje.

## 2. Korzeń artefaktów i jego powiązanie

- [x] 2.1 Dodaj do `scripts/` rozstrzyganie korzenia `<katalog narzędzia>/.tmp/<nazwa-katalogu-repozytorium>/data/` wraz z zapisem powiązania: plik w korzeniu niosący ścieżkę korzenia repozytorium, dla którego korzeń powstał. Dołóż testy: projekt w dowolnej ścieżce, nazwa katalogu ze znakami wymagającymi cytowania, dwa repozytoria o tej samej nazwie katalogu (drugie wykrywa niezgodność), korzeń bez pliku powiązania. Weryfikacja: testy zielone.
- [x] 2.2 Dodaj rozstrzyganie „czy proces jest tu używany" oparte wyłącznie na zgodnym powiązaniu; brak korzenia i niezgodne powiązanie dają ten sam wynik negatywny. Dołóż testy na trzy stany: brak korzenia, powiązanie zgodne, powiązanie wskazujące inną ścieżkę. Weryfikacja: testy zielone.
- [x] 2.3 Dodaj zakładanie magazynu przez `openspec store setup <id> --path <korzeń>/data --no-init-git`: korzeniem rejestracji jest `data/`, bo CLI sam tworzy w nim `openspec/{specs,changes}` i `.openspec-store/`, a `register` odpada, bo rejestruje magazyn istniejący. Rozstrzygnij nazwę warsztatu: jest nią identyfikator zmiany OpenSpec, gdy zmiana istnieje, a w przeciwnym razie nazwa podana przez człowieka; `openspec` i `.openspec-store` są zarezerwowane, separator ścieżki w nazwie jest odrzucany, a wznowienie pracy nad zmianą zarchiwizowaną korzysta z warsztatu o tej samej nazwie, bez zakładania drugiego. Weryfikacja: testy na pięć przypadków zielone, w korzeniu nie powstaje repozytorium gita.
- [x] 2.4 Dodaj rozstrzyganie katalogu narzędzia jedną funkcją wspólną dla obu harnessów, tak by Claude i Codex trafiały do tego samego korzenia dla tego samego projektu. Weryfikacja: test uruchamiający rozstrzyganie w obu wariantach środowiska zwraca tę samą ścieżkę.

## 3. Wykrywanie wariantu i hostingu

- [x] 3.1 Przepisz `scripts/detect.sh` na wykrywanie wariantu ze środowiska harnessu i hostingu z adresu zdalnego, bez czytania i bez zapisu plików stanu. Zdefiniuj wynik dla: tylko Claude, tylko Codex, oba, żaden, brak zdalnego, kilka zdalnych wskazujących różne hostingi, hosting nierozpoznany. Przepisz `tests/test_detect.py` na ten kontrakt. Weryfikacja: testy zielone dla wszystkich siedmiu przypadków.
- [x] 3.2 Zastąp w `skills/ops-review/SKILL.md`, `skills/ops-ship/SKILL.md`, `skills/ops-critique/SKILL.md` i `skills/ops-execute/SKILL.md` odczyt `.aidevops/variant` i `.aidevops/host` wykryciem w czasie działania. Weryfikacja: testy zielone, te cztery pliki nie odwołują się do `.aidevops/`.

## 4. Wszyscy producenci plików

- [x] 4.1 Zmień w `skills/ops-feature/SKILL.md` miejsce artefaktów zmiany na magazyn z `--store`, a plany, diagramy i notatki na warsztat funkcjonalności; dopisz zakaz tworzenia `openspec/` w projekcie i rozróżnienie artefaktu procesu od zamówionej zmiany produktu. Weryfikacja: testy zielone.
- [x] 4.2 Zmień w `skills/ops-ship/SKILL.md` miejsce `scope.txt`, `pr-body.md` i `handoff.md` na magazyn; krok commitujący dotyczy wyłącznie zamówionej zmiany produktu, nigdy artefaktów procesu. Weryfikacja: testy zielone.
- [x] 4.3 Zmień w `skills/ops-review/SKILL.md` miejsce sekcji dowodów na magazyn i dopisz, że dowód niesie dwie wartości: identyfikator treści kodu oraz odcisk ocenianych artefaktów z korzenia. Weryfikacja: testy zielone.
- [x] 4.4 Zmień w `codex/agents/worker.toml`, `tester.toml` i `reviewer.toml` ścieżki czytane i zapisywane na magazyn projektu zamiast `openspec/changes/` względem projektu; odśwież kopie w `~/.codex/agents/` przez `install.sh`. Weryfikacja: testy na treść trzech plików zielone, `grep` nie pokazuje w nich ścieżek względnych do projektu.
- [x] 4.5 Zmień w `skills/ops-feature/SKILL.md` miejsce zapisu ADR-ów na warsztat funkcjonalności i usuń nakaz dopisywania do instrukcji projektu — zostaje podanie treści człowiekowi. Weryfikacja: testy zielone.
- [x] 4.6 Dopisz w `skills/ops-feature/SKILL.md` i `skills/ops-execute/SKILL.md` podawanie ścieżki w warsztacie przy przekazywaniu sterowania instrukcji wytwarzającej plik, w szczególności `superpowers:writing-plans`, oraz zachowanie, gdy ta instrukcja nie przyjmuje alternatywnej ścieżki. Dołóż test scenariuszowy przechodzący przez delegację i powrót, sprawdzający każdy zapis. Weryfikacja: testy zielone.
- [x] 4.7 Dopisz w `skills/init/SKILL.md` nazwanie granicy: przekierowanie obowiązuje przy wywołaniach przez skille tego narzędzia, a dla instrukcji wywołanej bezpośrednio wymaga linii w globalnym pliku instrukcji człowieka — podaj tę linię, nie zapisuj jej. Weryfikacja: test zielony.
- [x] 4.8 Zmień źródło szablonów `handoff.md` i `evidence.md` na katalog instalacji narzędzia. Weryfikacja: test zielony, skille nie oczekują kopii w projekcie.
- [x] 4.9 Zmień w `skills/ops-critique/SKILL.md` miejsce wejść krytyki i zapisu `critique.md` na magazyn zmiany. Weryfikacja: test zielony, plik nie wskazuje ścieżek względnych do projektu.

## 5. Bramka jakości z rekonesansu

- [x] 5.1 Zdefiniuj w `skills/ops-discover/SKILL.md` kontrakt raportu wykonywalnego przez hook: ścieżka w korzeniu, jednoznaczne pole komendy, katalog jej uruchomienia, kolejność źródeł przy ustalaniu komendy (menedżer zadań ekosystemu, cel kontrolny istniejącego pliku budowania, konfiguracja testów) oraz sposób, w jaki człowiek podaje komendę brakującą. Obecność przypadkowego pliku budowania bez celu kontrolnego nie ma pierwszeństwa nad działającą komendą projektu. Weryfikacja: testy na kolejność źródeł i na pole komendy zielone.
- [x] 5.2 Dopisz obsługę raportu nieważnego: brak pliku, uszkodzona treść, brak pola komendy, raport starszy niż zmiana konfiguracji testów albo gałęzi. Każdy z tych stanów znaczy „komenda nieustalona". Weryfikacja: testy na cztery stany zielone.
- [x] 5.3 Przepisz `scripts/stop-gate.sh` na komendę z raportu, z odmową przy komendzie nieustalonej, ograniczoną predykatem z 2.2. Dołóż testy w `tests/test_hooks.py`: komenda zielona, komenda czerwona, komenda nieustalona w projekcie używającym procesu, repozytorium bez korzenia, wywołanie z podkatalogu, brak programu uruchamiającego komendę. Weryfikacja: sześć testów zielonych.
- [x] 5.4 Zawęź obietnicę kontroli przy wypchnięciu: `templates/pre-push` zostaje jako opcja, `init` podaje komendę włączającą ją u człowieka, a dokumentacja nie twierdzi, że obowiązuje domyślnie. Weryfikacja: test na obecność komendy w raporcie i na brak twierdzenia o domyślnej ochronie.

## 6. Dokumenty architektury i ich bramka

- [x] 6.1 Dodaj rozstrzyganie ścieżek dokumentów architektury względem korzenia artefaktów, wspólne dla rekonesansu, renderera, bramki zgodności i raportu. Weryfikacja: test, że wszystkie cztery wskazują ten sam katalog.
- [x] 6.2 Zmień `scripts/render_arch.py` i `skills/ops-discover/SKILL.md` na te ścieżki; krok odświeżenia nie tworzy commita w projekcie docelowym. Weryfikacja: testy zielone, zapis poza projektem, istniejący katalog dokumentacji projektu nietknięty.
- [x] 6.3 Przenieś bramkę zgodności obrazu ze źródłem na te same ścieżki i rozstrzygnij, kto ją uruchamia, skoro w cudzym projekcie nie jest częścią jego komendy testów. Weryfikacja: test, że bramka nie przechodzi, gdy obraz jest nieaktualny wobec źródła w korzeniu.
- [x] 6.4 Dopisz do raportu ścieżki do skopiowania przez człowieka wraz z informacją, że od skopiowania odświeżanie jest jego sprawą. Weryfikacja: test zielony.

## 7. init jako rozpoznanie i raport

- [x] 7.1 Usuń ze `scripts/init.sh` kopiowanie plików, dopisywanie do `.gitignore`, ustawianie konfiguracji repozytorium oraz zarządzanie CI, szablonami PR/MR, `.claude/settings.json` i agentami Codexa w projekcie. Przepisz `tests/test_init.py` na nowy kontrakt. Weryfikacja: testy zielone.
- [x] 7.2 Przepisz raport `init`: wariant, hosting, komenda bramki albo informacja, czego nie ustalono; czego narzędzie nie zapewnia (kontrola serwerowa, szablon opisu zmiany, kontrola przy wypchnięciu); pozostałości po starszej wersji narzędzia nazwane jako zbędne, bez usuwania; treść reguł do wklejenia dla człowieka wraz z nazwaniem, co traci bez niej. Weryfikacja: testy na pięć elementów raportu zielone.
- [x] 7.3 Przepisz `skills/init/SKILL.md`: żadnego kopiowania, żadnego commita, zakończenie raportem. Weryfikacja: testy na brak instrukcji commitowania zielone.
- [x] 7.4 Dopiero teraz dołóż globalną asercję, że żaden plik w `skills/`, `codex/agents/` i `scripts/` nie odwołuje się do `.aidevops/`. Weryfikacja: asercja zielona — wcześniej byłaby czerwona, bo odwołania usuwają zadania 3.2, 4.8 i 7.3.

## 8. Dowód zerowego śladu

- [x] 8.1 Zastąp kryterium „puste `git status --porcelain`" porównaniem stanu repozytorium przed i po: pliki śledzone, nieśledzone, **ignorowane**, konfiguracja repozytorium i jego plik wykluczeń, z jawnym rozróżnieniem zmian należących do zamówionej pracy. Weryfikacja: test wykrywa podrzucony plik ignorowany i zmianę konfiguracji, które stare kryterium przepuszczało.
- [x] 8.2 Rozszerz `tests/e2e_smoke.sh`: przebieg procesu bez zamówionej zmiany produktu nie zmienia stanu repozytorium wedle kryterium z 8.1, a przebieg ze zmianą produktu zmienia dokładnie jej pliki. Wylicz w teście etapy, które faktycznie uruchomiono. Weryfikacja: `make e2e` PASS, oba przebiegi obecne.
- [x] 8.3 Zaktualizuj `README.md`: instalacja raz na maszynę jako jedyny krok, brak inicjalizacji projektu, korzeń artefaktów i jego układ, bramka z komendy projektu, kontrola przy wypchnięciu jako opcja. Weryfikacja: `README` nie zawiera kroku inicjalizacji projektu jako wymaganego.

## 9. Dogfooding w tym repozytorium

- [ ] 9.1 Rozstrzygnij i zapisz, co w tym repozytorium jest artefaktem procesu (`openspec/`, `docs/adr/`), a co jego produktem (`README.md`, `AGENTS.md`, `templates/`, `skills/`, `scripts/`, `docs/ARCHITECTURE.md` jako dokumentacja produktu). Przedstaw człowiekowi plan migracji z wyliczeniem, co przestanie być wersjonowane, i **zatrzymaj się po zgodę**. Weryfikacja: decyzja w `evidence.md` przed jakimkolwiek usunięciem.
- [ ] 9.2 Po zgodzie przygotuj konsumentów: zaktualizuj testy i skrypty czytające `openspec/specs/` oraz `docs/adr/` tak, by czytały z korzenia. Weryfikacja: bramka zielona, gdy zawartość istnieje w obu miejscach.
- [ ] 9.3 Skopiuj zawartość do korzenia i porównaj pełny manifest oraz treść plik po pliku, w tym archiwa, konfigurację i niezacommitowane dowody. Weryfikacja: zero różnic, wynik w `evidence.md`.
- [ ] 9.4 Uruchom walidację w nowym miejscu. Weryfikacja: `openspec validate --strict` przechodzi dla każdej zmiany w korzeniu.
- [ ] 9.5 Dopiero teraz usuń źródło z drzewa jednym commitem, zostawiając w `README` wskazanie, gdzie zawartość leży. Weryfikacja: bramka zielona, porównanie stanu z 8.1 pokazuje wyłącznie zamierzone usunięcia.
- [ ] 9.6 Odbiór na świeżym klonie bez prywatnego korzenia autora: proces daje się uruchomić, a brak korzenia jest nazwany, nie wysypuje się. Weryfikacja: wynik w `evidence.md`.

## 10. Weryfikacja całości

- [x] 10.1 Uruchom bramkę jakości i zapisz wynik w `evidence.md` wraz z identyfikatorem treści kodu i odciskiem artefaktów. Weryfikacja: zielona.
- [x] 10.2 Dowód użyteczności: przeprowadź jedną zmianę produktu pełnym procesem w cudzym repozytorium. Weryfikacja: w projekcie zmieniły się wyłącznie pliki tej zmiany, żaden artefakt procesu; wynik w `evidence.md`.
- [ ] 10.3 Uruchom weryfikację zgodności implementacji ze specem. Weryfikacja: werdykt PASS z oboma identyfikatorami w `evidence.md`.

## Workflow follow-up

- Uruchom `ops-critique` ponownie po tych poprawkach — pierwszy przebieg dał FAIL z dziesięcioma blokerami i trzeba potwierdzić, że zamknięte.
- Uruchom `ops-review init-no-footprint` przed scaleniem.
- Uruchom `ops-ship init-no-footprint`; praca agenta kończy się na lokalnym commicie.
- Dopiero po scaleniu tej zmiany zabierz się za `ops-architect`, bo jej etap diagramu zapisuje artefakty i musi korzystać z korzenia.
