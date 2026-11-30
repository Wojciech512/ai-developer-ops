# Design

## Context

**Kolejność wobec `ops-feature-router`.** Delta do `architecture-discovery` modyfikuje wymaganie o wywoływaniu rekonesansu przez init i po scaleniu zmiany, które modyfikuje też zmiana `ops-feature-router` (dodaje scenariusze o pominiętym `archive-refresh` i o braku zapisu zakresu). Blok MODIFIED w tej zmianie jest oparty na jej wersji, więc `ops-feature-router` MUSI zostać zarchiwizowany pierwszy — inaczej archiwizacja odrzuci blok za pominięcie istniejących scenariuszy.

**Cel zmienił się po pierwszym planie.** Pierwotnie ta zmiana ukrywała ślad instalacji w `.aidevops/` i `.git/info/exclude`. Teraz celem jest brak instalacji: nic nie powstaje w projekcie docelowym, a artefakty procesu żyją w magazynie OpenSpec zarejestrowanym poza nim. `critique.md` i `evidence.md` pochodzą z poprzedniego celu i zostają jako zapis historyczny — ich ustalenia o `.git/info/exclude` i o resolverze układu przestały mieć przedmiot.

Motywacja: `proposal.md` — Why. Wymagania: `specs/project-bootstrap/spec.md` oraz delty do `architecture-discovery` i `agent-guardrails`.

Stan, który kształtuje podejście:

- Trzy z czterech warstw są już globalne. `hooks/hooks.json` rejestruje wszystkie cztery hooki na poziomie pluginu przez `${CLAUDE_PLUGIN_ROOT}`. Skille czytane są z katalogu instalacji. `~/.codex/agents/` zawiera już pięciu agentów Codexa, kładzie ich `install.sh`.
- `scripts/init.sh` kopiuje dziewięć plików (`AGENTS.md`, `Makefile`, `pre-push`, szablony PR/MR, CI, `settings.json`, agenci Codexa, `config.toml`) i dopisuje `.aidevops/` do śledzonego `.gitignore`.
- Skille czytają z projektu dokładnie dwie wartości: `.aidevops/variant` i `.aidevops/host`. Reszta zależności to szablony `handoff.md` i `evidence.md`.
- OpenSpec ma mechanizm magazynów: `openspec store setup|register|list|unregister`, a komendy czytające i piszące przyjmują `--store <id>`. Dzięki temu artefakty nie muszą leżeć w drzewie projektu, choć domyślna resolucja idzie w górę drzewa.
- `scripts/stop-gate.sh` i `templates/pre-push` szukają celu `check` w `Makefile`. Bez `Makefile` nie mają czego uruchomić.
- Harness zostawia ślad w środowisku: Claude Code ustawia `CLAUDE_PLUGIN_ROOT` dla hooków, a sesja z Codeksem `CODEX_COMPANION_SESSION_ID`. To jest materiał na wykrywanie wariantu po stronie skryptów.
- Katalog narzędzia jest jeden dla obu harnessów, bo `~/.ai-developer-ops` wskazuje to samo drzewo, z którego czyta plugin Claude i z którego `install.sh` kopiuje agentów Codexa. Rozstrzyganie korzenia musi iść przez jedną funkcję, która zwraca ten katalog niezależnie od tego, który harness pyta — inaczej oba harnessy zbudowałyby osobne korzenie dla tego samego projektu.

## Goals / Non-Goals

**Goals:**

- Narzędziownik, który wystarczy sklonować raz na maszynę i używać wszędzie, bez kroku inicjalizacji w projekcie.
- Zero plików narzędzia w projekcie docelowym — mierzone pustym `git status --porcelain` po pełnym przebiegu.
- Zachowanie wszystkich dzisiejszych funkcji: specyfikacje, plany, dowody, diagramy, rekonesans. Zmienia się ich miejsce, nie istnienie.
- Uczciwe nazwanie granic: czego narzędzie nie zapewnia i co przestaje obowiązywać poza skillami.

**Non-Goals:**

- Migracja projektów zainicjalizowanych po staremu. Pliki już śledzone zostają; raport je nazywa.
- Zarządzanie treścią, którą hosting czyta wyłącznie z repozytorium: CI i szablon opisu zmiany. Narzędzie podaje materiał, człowiek decyduje.
- Przenoszenie magazynów między maszynami. Rejestracja magazynu jest stanem lokalnym; jeśli człowiek chce go wersjonować, robi to sam.
- Zmiana zachowania hooków poza zakresem bramki jakości.

## Decisions

### Instalacja raz na maszynę, wykrywanie przy każdym użyciu

`init` przestaje być instalatorem, bo trzy z czterech warstw już nie wymagają instalacji w projekcie. Zostaje rozpoznanie i raport. Wariant ustala harness wykonujący skill — po stronie skryptów ze zmiennych środowiskowych, które każdy harness zostawia; po stronie skilla wprost z tego, kto go wykonuje. Hosting ustala adres zdalnego. Obie wartości liczone za każdym razem, bo plik stanu w projekcie jest dokładnie tym, czego nie chcemy.

Rozważana alternatywa: trzymać wariant i hosting w stanie lokalnym narzędzia, kluczowanym ścieżką projektu. Odrzucona — to ten sam plik stanu, tylko schowany gdzie indziej, a wartości i tak da się ustalić taniej niż koszt utrzymywania cache'u, który może się rozjechać z rzeczywistością po zmianie zdalnego.

### Jeden korzeń artefaktów: `.tmp/<projekt>/data/`

Wszystko, co powstaje w trakcie pracy poza zamówioną zmianą produktu, leży pod `<katalog narzędzia>/.tmp/<nazwa-projektu>/data/`, niezależnie od tego, gdzie leży projekt.

Gwarancja ma dwie różne mocy i nie wolno ich mieszać. W cudzym repozytorium jest **pełna**: artefakt tam nie leży, więc nie ma czego zacommitować. W repozytorium narzędzia jest **częściowa**: `.gitignore` wyłącza `.tmp/` ze zwykłego dodawania do indeksu, ale nie blokuje `git add -f`, nie odśledza plików już śledzonych i nie obejmuje osobnego repozytorium utworzonego w środku — dlatego `store setup` dostaje `--no-init-git`. Pierwsza wersja tego projektu twierdziła, że ignorowanie nie chroni przed `git add -A`; to było błędne dla plików nieśledzonych i zostało poprawione.

Układ pod korzeniem jest dwuczęściowy, bo dwie rzeczy mają różne wymagania. Magazyn specyfikacji rejestruje się **korzeniem `data/`**, nie `data/openspec/` — sprawdzone empirycznie: `openspec store setup <id> --path <...>/data --no-init-git` tworzy w podanym korzeniu `openspec/{specs,changes}` oraz `.openspec-store/store.yaml`, czyli sam daje żądany `data/openspec/`. Rejestracja `data/openspec/` jako korzenia dałaby `data/openspec/openspec/`. Operacją tworzącą jest `setup`, nie `register`: ten drugi rejestruje magazyn **istniejący** i odrzuca niekompletny korzeń. `--no-init-git` jest konieczne, bo `setup` domyślnie robi `git init` z commitem, a nie chcemy repozytorium w repozytorium.

Tam muszą leżeć propozycja, projekt, zadania i dowody, bo tylko taką strukturę rozpoznaje CLI i tylko wtedy działają `validate`, `status` i `archive`. `data/<nazwa-funkcjonalności>/` jest warsztatem jednej rzeczy na plany, diagramy i notatki, czyli na wszystko, czego CLI nie zna. Nazwa funkcjonalności `openspec` jest zarezerwowana i odrzucana, bo kolidowałaby z magazynem.

**Co wchodzi do projektu, a co nie.** Poza korzeń idą artefakty narzędzia i procesu. Zamówiona zmiana produktu — kod, testy, dokumentacja projektu i jej commit — powstaje w projekcie, bo jest celem pracy. Bez tego rozróżnienia pełny proces i wymaganie zerowego śladu wykluczają się wzajemnie; pierwsza wersja tego specu miała dokładnie ten błąd i wyłapała go krytyka.

Rozważane alternatywy. *Wszystko płasko w folderze funkcjonalności* — najbliższe intuicji „jeden katalog na jedną rzecz", odrzucone, bo dla obcych projektów traciliśmy walidację i status zmiany, a spójności artefaktów pilnowałby wtedy wyłącznie sam skill. *Magazyn wewnątrz folderu funkcjonalności* — odrzucone, bo OpenSpec dokłada własne `changes/<id>/`, więc nazwa funkcjonalności dublowałaby się w ścieżce. *Katalog `openspec/` w projekcie ukryty w `.git/info/exclude`* — pierwotny pomysł tej zmiany, odrzucony, bo plik nadal jest w projekcie, wykluczenie nie działa na pliki już śledzone i nie chroni przed `git add -f`. *`$TMPDIR`* — odrzucone, bo artefakt ma przeżyć restart maszyny.

Nazwą projektu jest nazwa katalogu jego repozytorium, a kolizję rozstrzyga **jawne powiązanie**: korzeń niesie plik z zapisaną ścieżką korzenia repozytorium, dla którego powstał, sprawdzany przed każdym użyciem jego zawartości. Niezgodność to odmowa użycia, nie ostrzeżenie — inaczej drugi projekt o tej samej nazwie katalogu uruchomiłby komendę i plan pierwszego. To powiązanie jest też jedynym predykatem, po którym mechanizmy globalne rozstrzygają, czy proces jest w danym repozytorium używany.

**Koszt przyjęty świadomie:** rejestracja magazynu jest stanem lokalnym maszyny, a korzeń leży w katalogu narzędzia. Klon narzędziownika na drugim komputerze nie zobaczy planów z pierwszego. Narzędzie tego nie rozwiązuje; mówi, gdzie korzeń leży, żeby człowiek mógł go wersjonować osobno, jeśli chce.

### Obce instrukcje: przekierowanie przy delegacji, granica nazwana

Reguła korzenia obowiązuje każdą instrukcję wytwarzającą plik, także `superpowers:writing-plans`, które domyślnie pisze do drzewa projektu. Nasze skille nie mogą edytować obcego plugina, więc przekierowanie działa przez podanie ścieżki w momencie przekazania sterowania — a to pokrywa wyłącznie wywołania idące przez nasze skille.

Dla instrukcji wywołanej przez człowieka bezpośrednio nie mamy mechanizmu i nie wolno udawać, że mamy: jedynym miejscem, które przebija instrukcje skilla, jest globalny plik instrukcji użytkownika. Narzędzie podaje linię do dopisania tam i mówi, że bez niej gwarancja obowiązuje tylko wewnątrz jego skilli. To jest uczciwa granica, nie luka do zamiecenia.

### Bramką jest komenda projektu, a jej brak blokuje

Bramka przestaje być plikiem wnoszonym do projektu i staje się komendą, którą ten projekt już ma, ustaloną przez rekonesans. `stop-gate` i `pre-push` biorą ją z raportu. Nieustalona komenda **blokuje**, bo niemożność oceny nie jest zgodą — to ta sama zasada, którą `docs/adr/0003` ustalił dla bramki fail-closed.

Granica odmowy jest konieczna: hooki są globalne, więc uruchamiają się też w repozytorium, w którym nikt nie prowadzi zmiany tym procesem. Bezwarunkowa odmowa blokowałaby każdą turę w każdym cudzym projekcie na maszynie.

Predykat musi być rozstrzygalny, a „istnieje magazyn" nim nie jest: magazyn zostaje po archiwizacji, może zniknąć w trakcie pracy, a nazwa katalogu nie jest unikalna. Predykatem jest więc **korzeń artefaktów z powiązaniem zgodnym z bieżącym repozytorium**. Brak korzenia, jak i powiązanie wskazujące inną ścieżkę, znaczą to samo: proces nie jest tu używany, przepuść. Usunięcie korzenia w trakcie pracy wyłącza bramkę i mechanizm ma to powiedzieć, zamiast odtwarzać stan, żeby ją odzyskać.

### Kontrola przy wypchnięciu przestaje być obietnicą

Gitowy `pre-push` wymaga pliku hooka w repozytorium albo wpisu `core.hooksPath` w jego konfiguracji — oba są śladem, który ta zmiana usuwa. Cztery globalne hooki pluginu to hooki harnessu, nie gita, więc **nie zastępują** kontroli przy wypchnięciu wykonywanym przez człowieka; `deny-push` blokuje agenta, a nie weryfikuje jakości. Obietnica się więc zawęża: bramka agenta zostaje mechaniczna przez hook kończący turę, a kontrola przed wypchnięciem staje się opcją, której komendę raport podaje człowiekowi do uruchomienia u siebie. Dla harnessu bez hooków egzekwowanie jest instrukcyjne i spec tego nie ukrywa — globalna instalacja agentów Codexa nie daje mu hooków Claude Code.

Rozważana alternatywa: zostawić kopiowanie hooka jako jedyny wyjątek od zera śladu. Odrzucona, bo wyjątek w regule „nic nie wchodzi do projektu" kasuje jej sprawdzalność, a `.git/config` i tak nie jest widoczny w `git status`, więc ślad byłby cichy.

### Producenci plików to nie tylko nasze skille

Przekierowanie ścieżek musi objąć każdego, kto zapisuje, nie tylko `ops-feature`. Lista: `ops-ship` (`scope.txt`, `pr-body.md`, `handoff.md`), `ops-review` (sekcje w `evidence.md`), `ops-architect` (diagramy), `ops-feature` (ADR-y i dopisek do instrukcji projektu), agenci Codexa `worker`, `tester` i `reviewer` — ci ostatni czytają i zapisują `openspec/changes/<id>/` względem projektu i są instalowani globalnie, co jest osobną sprawą od tego, gdzie zapisują. Wyłączenie ich z zakresu dlatego, że `install.sh` kładzie je raz na maszynę, było pomyłką kategorialną w pierwszej wersji planu.

### Bramka dokumentów przenosi się razem z dokumentami

Przeniesienie producenta dokumentów bez przeniesienia jego bramki daje kontrolę, która przechodzi, nie sprawdzając niczego: `docs-fresh` porównuje literalne `docs/architecture.puml`, więc po przeniesieniu źródła nie miałaby czego porównać. Ścieżki bramki rozstrzyga ten sam mechanizm, co ścieżki dokumentów, a w cudzym projekcie kontrola dokumentów nie jest częścią jego komendy testów — uruchamia ją krok procesu, nie bramka projektu.

### Dowód wiąże i kod, i artefakty

Identyfikator treści, który `ops-review` zapisuje przy werdykcie, obejmuje drzewo kodu. Po wyprowadzeniu speców i zadań do ignorowanego korzenia zmiana wymagań nie zmieni tego identyfikatora, więc można by zmienić spec po weryfikacji i nadal pokazywać ten sam PASS. Dowód musi więc nieść dwie wartości: identyfikator treści kodu i odcisk ocenianych artefaktów z korzenia.

### Szablony z katalogu instalacji

`handoff.md` i `evidence.md` są czytane z katalogu narzędzia, nie z kopii w projekcie. Znika cała klasa błędu, która ugryzła przy poprzedniej zmianie: kopia w `.aidevops/` zdryfowała względem źródła w `templates/`, a przepisanie pliku na podstawie kopii skasowało wartość z enuma. Jedno źródło, zero odświeżania po stronie projektu.

### `AGENTS.md` jako treść, nie plik instalowany

Reguły mechaniczne niosą globalne hooki, więc działają bez żadnego pliku. Reguły instrukcyjne obowiązują wewnątrz skilli, bo skille je zawierają. Poza skillami, w zwykłej rozmowie z agentem w cudzym projekcie, nie obowiązują — i to trzeba powiedzieć wprost, zamiast udawać. Kto chce je mieć wiążące wszędzie, dostaje treść do wklejenia i robi to sam.

### Narzędziownik dogfooduje regułę w pełni

Decyzja człowieka: `ai-developer-ops` też trzyma swoje artefakty w magazynie poza repozytorium, a nie w `openspec/` i `docs/adr/` w drzewie. Zaleta: reguła nie ma wyjątku, więc nie da się jej obejść „bo to narzędzie". Koszt, zgłoszony i zaakceptowany: ADR-y, specyfikacje i dowody przestają być wersjonowane razem z kodem, który opisują, więc klon z GitHuba nie niesie historii decyzji, a CI nie może sprawdzić spójności specu z kodem. Migracja obecnej zawartości `openspec/` i `docs/adr/` do magazynu jest osobnym zadaniem w tym planie i wymaga potwierdzenia przed usunięciem czegokolwiek z historii drzewa.

### Co odpada z poprzedniego planu

Strategia `.git/info/exclude`, `.aidevops/Makefile`, wspólny resolver układu dokumentów, przekazywanie pliku bramki do wywołań zagnieżdżonych i symlinkowanie stanu do worktree — wszystkie były środkami do ukrycia plików, które teraz w projekcie nie powstają. Ustalenia empiryczne z `evidence.md` o tych mechanizmach zostają jako zapis, dlaczego ta droga była gorsza.

## Risks / Trade-offs

- Rejestracja magazynu to stan lokalny maszyny → narzędzie mówi, gdzie magazyn leży; wersjonowanie go jest decyzją człowieka, a brak magazynu na innej maszynie jest nazwany, nie obchodzony plikiem w projekcie.
- Globalna odmowa przy nieustalonej bramce mogłaby zablokować pracę w cudzych repozytoriach → odmowa obowiązuje tylko tam, gdzie istnieje magazyn powiązany z projektem, czyli tam, gdzie proces jest używany.
- Wykrywanie wariantu ze zmiennych środowiskowych jest wrażliwe na zmiany w harnessach → wartość nieustalona jest nazwana jako nieustalona i nie jest zastępowana domyślną; skill mówi, czego nie wie.
- Narzędziownik traci w repo trail decyzji → koszt zgłoszony i zaakceptowany przez człowieka; migracja jest osobnym zadaniem z potwierdzeniem, a nie skutkiem ubocznym.
- Rekonesans przestaje pisać do `docs/`, więc projekt traci dokumentację architektury, którą dotąd dostawał → raport podaje ścieżki w magazynie do skopiowania, a decyzja o wersjonowaniu należy do człowieka.

## Migration Plan

Projekty zainicjalizowane po staremu: pliki pozostają, raport je nazywa jako zbędne, narzędzie ich nie usuwa.

To repozytorium: migracja własnych artefaktów jest zadaniem z jawnym potwierdzeniem i **ustaloną kolejnością**, bo usunięcie przed przygotowaniem konsumentów łamie wymóg zielonej bramki po każdym zadaniu. Kolejność: przygotuj konsumentów (testy i skrypty czytające `openspec/specs/` oraz `docs/adr/`), skopiuj zawartość do korzenia, porównaj pełny manifest i treść plik po pliku, uruchom walidację w nowym miejscu, i dopiero wtedy usuń źródło jednym commitem. `openspec list` nie jest dowodem — nie pokazuje archiwów, konfiguracji, ADR-ów ani niezacommitowanych dowodów. Odbiór obejmuje świeży klon repozytorium bez prywatnego korzenia autora: musi dać się w nim pracować.

Wycofanie: przywrócenie `scripts/init.sh` i czytania `.aidevops/` odtwarza zachowanie, ale **nie** odtwarza artefaktów powstałych już w korzeniu — te trzeba skopiować z powrotem ręcznie, bo nie są wersjonowane. To jest cena decyzji o pełnym dogfoodingu i jest przyjęta świadomie.

Zakres własnych dokumentów wymaga rozstrzygnięcia przed migracją: `openspec/` i `docs/adr/` są artefaktami procesu i idą do korzenia, a `README.md` i `AGENTS.md` tego repozytorium są jego produktem i zostają śledzone. Pierwsza wersja planu wyłączała to repozytorium z migracji i jednocześnie nakazywała migrację — sprzeczność wskazana przez krytykę.
