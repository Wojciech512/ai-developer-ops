# Spec Delta

## ADDED Requirements

### Requirement: Raport rekonesansu jest jedynym źródłem komendy bramki jakości

Rekonesans SHALL ustalić komendę, którą projekt uruchamia swoje kontrole, i podać ją w raporcie w formie gotowej do wykonania. Ta komenda SHALL być jedynym źródłem bramki jakości dla wszystkich konsumentów: mechanizmu kończącego turę, hooka przed wypchnięciem i definicji ukończenia pracy. Żaden konsument SHALL NOT rozstrzygać bramki własnym domysłem ani zakładać konkretnego menedżera zadań.

#### Scenario: Projekt z menedżerem zadań swojego języka

- **WHEN** rekonesans analizuje projekt, którego kontrole uruchamia menedżer zadań jego ekosystemu
- **THEN** raport podaje tę komendę jako bramkę jakości
- **AND** nie proponuje wprowadzenia do projektu własnego pliku bramki

#### Scenario: Projekt z własnym plikiem budowania

- **WHEN** projekt ma plik budowania z celem uruchamiającym kontrole
- **THEN** raport podaje ten cel jako bramkę
- **AND** plik budowania projektu jest wyłącznie czytany, nigdy zmieniany

#### Scenario: Komendy nie da się ustalić

- **WHEN** rekonesans nie znajduje żadnej komendy kontroli
- **THEN** raport mówi to wprost i nie podaje wartości domyślnej
- **AND** nazywa skutek: bramka pozostaje nieustalona, więc mechanizmy kończące pracę odmówią

### Requirement: Dokumenty architektury powstają poza projektem docelowym

Rekonesans SHALL zapisywać dokumenty architektury do magazynu powiązanego z projektem, nigdy do samego projektu. Bramka zgodności obrazu ze źródłem SHALL działać na tych samych ścieżkach. Rekonesans SHALL NOT zapisać niczego do drzewa projektu, nawet gdy projekt ma już katalog dokumentacji o tej nazwie.

#### Scenario: Rekonesans w cudzym projekcie

- **WHEN** rekonesans kończy pracę w projekcie, który nie jest narzędziem
- **THEN** model, źródło diagramu, obraz i dokument opisowy leżą w magazynie tego projektu
- **AND** `git status --porcelain` projektu pozostaje pusty

#### Scenario: Projekt ma własny katalog dokumentacji

- **WHEN** projekt ma katalog o nazwie, której narzędzie używało wcześniej dla swoich dokumentów
- **THEN** rekonesans go nie dotyka
- **AND** raport mówi, gdzie faktycznie leżą dokumenty

#### Scenario: Człowiek chce dokumenty w repozytorium

- **WHEN** człowiek chce mieć dokumenty architektury śledzone w swoim projekcie
- **THEN** rekonesans podaje ścieżki do skopiowania i mówi, że od tego momentu ich odświeżanie jest jego sprawą
- **AND** nie kopiuje ich samodzielnie

### Requirement: Ścieżki dokumentów są rozstrzygane względem korzenia artefaktów

Każda ścieżka zapisana w tej specyfikacji jako `docs/<nazwa>` SHALL oznaczać `<korzeń artefaktów projektu>/<nazwa>`, nie katalog w drzewie projektu. Rozstrzyganie SHALL być wspólne dla wszystkich konsumentów: rekonesansu, renderera, bramki zgodności obrazu ze źródłem i raportu. Żaden konsument SHALL NOT rozstrzygać tej ścieżki własnym domysłem.

#### Scenario: Rekonesans i bramka wskazują ten sam katalog

- **WHEN** rekonesans zapisuje dokumenty, a następnie uruchamiana jest bramka zgodności obrazu ze źródłem
- **THEN** oba operują na tym samym rozstrzygniętym katalogu w korzeniu artefaktów
- **AND** bramka nie zgłasza braku pliku, który rekonesans właśnie zapisał

#### Scenario: Projekt ma własny katalog o tej nazwie

- **WHEN** projekt ma w drzewie katalog `docs/`
- **THEN** żaden dokument narzędzia tam nie powstaje ani nie jest tam sprawdzany

## MODIFIED Requirements

### Requirement: Rekonesans jest wywoływany przez init i po scaleniu zmiany

Skill `init` SHALL wywołać `ops-discover` w miejsce własnego kroku rekonesansu i SHALL pozyskać z jego raportu wariant, hosting oraz komendy uruchomienia, budowania, testów i lintu, przy czym komenda kontroli jest bramką jakości tego projektu, a nie materiałem do wypełnienia pliku instalowanego w projekcie. Skill `ops-feature` SHALL po archiwizacji zmiany wywołać `ops-discover --refresh` z zapisanym zakresem tej zmiany, chyba że człowiek pominął etap `archive-refresh` decyzją podjętą przed przygotowaniem wydania — wtedy SHALL NOT wywołać odświeżenia, a pominięcie SHALL być już zapisane z powodem.

#### Scenario: Inicjalizacja repozytorium

- **WHEN** `init` dochodzi do kroku rekonesansu
- **THEN** wywołuje `ops-discover` i nie zawiera własnego opisu rekonesansu
- **AND** bramka jakości tego projektu pochodzi z raportu `ops-discover`
- **AND** `init` nie tworzy w projekcie żadnego pliku bramki

#### Scenario: Istniejący Makefile projektu nie dostał nowych celów

- **WHEN** `init` działa w projekcie, który ma własny `Makefile`
- **THEN** bramką jest cel kontrolny tego `Makefile`, jeśli taki istnieje, a w przeciwnym razie kolejna pozycja z ustalonej kolejności źródeł — obecność pliku budowania bez celu kontrolnego SHALL NOT wykluczać działającej komendy menedżera zadań projektu
- **AND** `Makefile` projektu nie jest zmieniany, przy czym jego odczyt pozostaje dozwolony, bo bywa jedynym źródłem komend budowania i testów dla raportu
- **AND** raport nie każe człowiekowi dopisywać celów, bo narzędzie nie wnosi własnych

#### Scenario: Zmiana zarchiwizowana

- **WHEN** `ops-feature` kończy archiwizację zmiany, a etap `archive-refresh` nie został pominięty
- **THEN** wywołuje `ops-discover --refresh` z zakresem zapisanym przed scaleniem

#### Scenario: Człowiek pominął odświeżenie architektury

- **WHEN** `ops-feature` kończy archiwizację zmiany, a etap `archive-refresh` został pominięty decyzją podjętą przed wydaniem
- **THEN** `ops-discover --refresh` nie jest wywoływany
- **AND** pominięcie wraz z powodem jest już zapisane w pliku przekazania i w treści PR/MR
- **AND** dokumenty architektury pozostają nietknięte, więc ich nieaktualność nie jest zgłaszana jako błąd procesu

#### Scenario: Zapis zakresu nie istnieje

- **WHEN** `ops-feature` dochodzi do odświeżenia, a plik zakresu zmiany jest pusty albo nie istnieje
- **THEN** odświeżenie jest pomijane jako niewykonalne, a nie jako decyzja człowieka
- **AND** agent mówi, czego brakuje, i NIE rozpoznaje całego repozytorium od nowa

### Requirement: Odświeżenie po scaleniu kończy się commitem

Odświeżenie po scaleniu zmiany SHALL zakończyć się zapisem dokumentów architektury do korzenia artefaktów projektu i SHALL NOT tworzyć commita w tym projekcie, bo dokumenty nie leżą w jego drzewie. Krok SHALL NOT zostawić pracy w stanie częściowym: albo wszystkie dokumenty są odświeżone, albo żaden. Gdy dokumenty są produktem samego repozytorium, w którym proces działa, commit SHALL powstać tam, bo wtedy są one treścią tego repozytorium.

#### Scenario: Odświeżenie zmieniło dokumenty

- **WHEN** odświeżenie po scaleniu zmienia źródło diagramu i dokument opisowy
- **THEN** zmienione dokumenty leżą w korzeniu artefaktów projektu wraz z odświeżonym obrazem
- **AND** `git status --porcelain` projektu pozostaje pusty

#### Scenario: Gałąź domyślna jest chroniona

- **WHEN** dokumenty są produktem repozytorium, w którym proces działa, a commit na gałąź domyślną nie jest możliwy
- **THEN** powstaje osobna gałąź i propozycja scalenia z szablonu projektu

#### Scenario: Człowiek trzyma dokumenty u siebie

- **WHEN** człowiek wcześniej skopiował dokumenty architektury do swojego repozytorium
- **THEN** odświeżenie dotyczy kopii w korzeniu artefaktów, a nie jego plików
- **AND** raport mówi, że aktualizacja jego kopii jest jego decyzją

### Requirement: AGENTS.md kieruje agenta do diagramu i wskazuje właściciela aktualizacji

Treść instrukcji projektu oferowana przez narzędzie SHALL zawierać: przed planowaniem przeczytaj dokument architektury; nieaktualność zgłoś w raporcie; nie poprawiaj diagramu w trakcie zadania. Instrukcja SHALL wskazywać `ops-discover` jako jedyny sposób aktualizacji diagramu oraz SHALL podawać ścieżkę w korzeniu artefaktów. Narzędzie SHALL NOT instalować tej treści w projekcie; brak jej u człowieka SHALL NOT być traktowany jako błąd.

#### Scenario: Agent napotyka nieaktualny diagram

- **WHEN** agent w trakcie zadania widzi, że diagram nie zgadza się z kodem
- **THEN** zgłasza to w raporcie
- **AND** nie zmienia źródła diagramu ani dokumentu opisowego w ramach tego zadania

#### Scenario: Zakaz nie blokuje odświeżenia przez narzędzie

- **WHEN** agent wykonuje krok odświeżenia architektury przez `ops-discover`
- **THEN** zakaz poprawiania diagramu w trakcie zadania go nie dotyczy

#### Scenario: Projekt bez instrukcji od narzędzia

- **WHEN** człowiek nie dodał tej treści do instrukcji swojego projektu
- **THEN** reguła obowiązuje wewnątrz skilli narzędzia
- **AND** raport mówi, że poza nimi nie obowiązuje, i podaje treść do wklejenia

### Requirement: Render diagramu rozróżnia brak narzędzia od nieudanego renderu

Krok renderu SHALL generować obraz diagramu ze źródła w korzeniu artefaktów, używając lokalnego `plantuml`, a gdy go nie ma, obrazu `plantuml/plantuml` w Dockerze. Brak obu narzędzi SHALL kończyć się ostrzeżeniem i powodzeniem kroku. Obecne narzędzie, które zawiodło, SHALL kończyć się niepowodzeniem. Krok SHALL NOT być wiązany z celem w pliku budowania projektu docelowego, bo narzędzie nie wnosi tam własnych celów.

#### Scenario: Brak plantuml i brak Dockera

- **WHEN** krok renderu jest uruchomiony bez lokalnego `plantuml` i bez Dockera
- **THEN** wypisuje ostrzeżenie z nazwą brakującego narzędzia i kończy się powodzeniem
- **AND** nie przerywa pozostałych kroków

#### Scenario: Narzędzie obecne, render nieudany

- **WHEN** krok renderu jest uruchomiony, a render zawodzi z powodu niedostępnego demona Dockera albo niepoprawnego źródła
- **THEN** kończy się niepowodzeniem i przekazuje komunikat narzędzia
- **AND** zapis wiążący obraz ze źródłem nie jest aktualizowany

#### Scenario: Projekt bez własnego celu renderu

- **WHEN** projekt docelowy nie ma w swoim pliku budowania żadnego celu renderu
- **THEN** krok renderu działa, bo nie zależy od celów projektu
- **AND** w projekcie nie powstaje żaden cel ani plik budowania

### Requirement: Bramka wiąże obraz ze źródłem po treści

Kontrola zgodności SHALL kończyć się błędem, gdy obraz diagramu nie został wygenerowany z aktualnej treści źródła. Zgodność SHALL być stwierdzana po sumie kontrolnej treści źródła, SHALL NOT po czasie modyfikacji plików. Brak źródła SHALL skutkować przejściem bez efektu. Kontrola SHALL operować na ścieżkach w korzeniu artefaktów i SHALL być uruchamiana przez krok procesu, a SHALL NOT być częścią komendy kontrolnej projektu docelowego, która o dokumentach narzędzia nic nie wie.

#### Scenario: Źródło zmienione bez ponownego renderu

- **WHEN** źródło jest zmienione bez ponownego renderu i kontrola zostaje uruchomiona
- **THEN** kontrola kończy się niepowodzeniem i nazywa nieodświeżony plik

#### Scenario: Świeży klon repozytorium

- **WHEN** repozytorium jest sklonowane, przez co czasy modyfikacji wszystkich plików są czasem klonowania, a zapisany obraz pochodzi z innej treści źródła
- **THEN** kontrola kończy się niepowodzeniem

#### Scenario: Render i źródło zgodne

- **WHEN** krok renderu zakończył się powodzeniem i źródło nie było potem zmieniane
- **THEN** kontrola przechodzi

#### Scenario: Repozytorium bez diagramu

- **WHEN** kontrola jest uruchomiona dla projektu, dla którego źródło diagramu nie istnieje
- **THEN** kontrola przechodzi i nie zgłasza błędu

#### Scenario: Komenda kontrolna cudzego projektu

- **WHEN** uruchamiana jest komenda kontrolna projektu docelowego
- **THEN** nie obejmuje ona zgodności obrazu ze źródłem, bo dokumenty leżą poza tym projektem
- **AND** brak tej kontroli w komendzie projektu nie jest zgłaszany jako błąd

