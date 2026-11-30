# Spec Delta

## Purpose

Określa, jak proces ai-developer-ops staje się dostępny w projekcie: bez instalacji czegokolwiek w tym projekcie, przez rozstrzyganie w czasie działania tego, co dotąd było zapisywane w plikach stanu. Capability odpowiada na pytanie, skąd narzędzie wie, w jakim harnessie i hostingu działa oraz czym jest bramka jakości tego projektu — i co robi, gdy nie potrafi tego ustalić.

## ADDED Requirements

### Requirement: Proces jest dostępny bez inicjalizacji projektu

Proces MUST być w pełni użyteczny w projekcie, w którym nigdy nie uruchomiono żadnej inicjalizacji. Instalacja MUST być wymagana wyłącznie raz na maszynę. Żaden skill MUST NOT wymagać obecności pliku stanu narzędzia w projekcie jako warunku działania.

#### Scenario: Pierwsze użycie w cudzym projekcie

- **WHEN** człowiek wywołuje skill procesu w repozytorium, w którym narzędzie nigdy nie było uruchamiane
- **THEN** skill działa i nie prosi o inicjalizację
- **AND** nie powstaje żaden plik ani wpis w konfiguracji tego repozytorium

#### Scenario: Repozytorium bez zdalnego i bez historii

- **WHEN** skill jest wywołany w świeżym repozytorium bez commitów i bez zdalnego
- **THEN** działa w zakresie, który da się ustalić, i nazywa to, czego ustalić nie może
- **AND** NIE tworzy plików stanu, żeby obejść brak informacji

### Requirement: Narzędzie nie wnosi do projektu własnych plików, ale zamówiona zmiana produktu powstaje w nim

Narzędzie MUST NOT tworzyć w projekcie docelowym plików własnych, MUST NOT dopisywać do plików projektu niezwiązanych ze zamówioną zmianą i MUST NOT zapisywać do konfiguracji repozytorium. Zamówiona zmiana produktu — kod, testy, dokumentacja projektu i jej commit — MUST powstawać w tym projekcie, bo jest celem pracy. Rozróżnienie MUST być jawne: ślad narzędzia zero, ślad zamówionej pracy dokładnie taki, o jaki człowiek poprosił.

#### Scenario: Pełny przebieg procesu w cudzym projekcie

- **WHEN** człowiek prowadzi zmianę produktu pełnym procesem
- **THEN** w projekcie zmieniają się wyłącznie pliki objęte zamówioną zmianą, plus commit tej zmiany
- **AND** żaden plik narzędzia, artefakt procesu ani wpis konfiguracji repozytorium nie powstaje

#### Scenario: Praca, która nie zmienia produktu

- **WHEN** człowiek prowadzi wyłącznie rozpoznanie albo projektowanie, bez zmiany produktu
- **THEN** porównanie stanu repozytorium przed i po nie wykazuje różnicy — także w plikach ignorowanych i w konfiguracji repozytorium
- **AND** historia nie zawiera commita utworzonego przez narzędzie

#### Scenario: Zamówiona zmiana dotyczy pliku, którego narzędzie też używa

- **WHEN** zamówiona zmiana obejmuje plik instrukcji projektu albo jego konfigurację bramki
- **THEN** narzędzie zmienia go jako przedmiot pracy, nie jako instalację
- **AND** raport nazywa tę zmianę jako część zamówienia, nie jako własny ślad

#### Scenario: Plik projektu o tej samej nazwie

- **WHEN** projekt ma własny plik o nazwie, którą narzędzie też używa
- **THEN** narzędzie go czyta, ale MUST NOT go modyfikować ani zastępować

#### Scenario: Człowiek chce artefakt u siebie

- **WHEN** człowiek chce mieć któryś z wytworzonych artefaktów w swoim repozytorium
- **THEN** narzędzie podaje jego ścieżkę do skopiowania
- **AND** NIE kopiuje go samo i NIE proponuje tego jako kroku procesu

### Requirement: Artefakty pracy mają jeden stały korzeń w katalogu narzędzia

Każdy plik pomocniczy wytworzony w trakcie pracy — czyli wszystko poza zamówioną zmianą produktu — MUST powstawać pod korzeniem `<katalog narzędzia>/.tmp/<nazwa-projektu>/data/`, niezależnie od tego, gdzie leży projekt. Nazwą projektu MUST być nazwa katalogu jego repozytorium. Korzeń MUST być wyłączony ze zwykłego dodawania do indeksu w repozytorium narzędzia, żeby artefakt nie trafił tam przez `git add -A`.

#### Scenario: Praca nad funkcjonalnością w obcym projekcie

- **WHEN** człowiek prowadzi zmianę w repozytorium leżącym gdziekolwiek na dysku
- **THEN** artefakty tej zmiany leżą pod korzeniem w katalogu narzędzia, w podkatalogu nazwanym jak katalog tego repozytorium
- **AND** w samym repozytorium nie powstaje żaden plik ani katalog

### Requirement: Pod korzeniem leży magazyn specyfikacji i warsztat funkcjonalności

Pod korzeniem projektu MUST istnieć magazyn specyfikacji `data/openspec/`, jeden na projekt, rejestrowany mechanizmem magazynów narzędzia specyfikacji i adresowany jawnie przy każdej komendzie. Obok niego MUST powstawać warsztat `data/<nazwa-funkcjonalności>/` na pliki jednej rzeczy: plany, diagramy i notatki. Propozycja, projekt, zadania i dowody zmiany MUST leżeć w magazynie, bo tam rozpoznaje je narzędzie specyfikacji.

#### Scenario: Dwie funkcjonalności w jednym projekcie

- **WHEN** człowiek pracuje nad dwiema rzeczami w tym samym projekcie
- **THEN** każda ma własny warsztat pod `data/`, nazwany tą rzeczą
- **AND** obie korzystają z jednego magazynu specyfikacji tego projektu

#### Scenario: Kolejna sesja w tym samym projekcie

- **WHEN** człowiek wraca do projektu, którego magazyn już istnieje
- **THEN** skill korzysta z istniejącego magazynu i istniejących warsztatów
- **AND** nie zakłada drugiego magazynu ani nie pyta o niego ponownie

#### Scenario: Korzeń nazwany jak inny projekt

- **WHEN** korzeń o tej nazwie istnieje, ale jest powiązany z repozytorium pod inną ścieżką
- **THEN** skill mówi to wprost i nie korzysta z jego zawartości
- **AND** NIE uruchamia komendy ani planu należącego do tamtego projektu

#### Scenario: Magazyn zarejestrowany, ale jego katalog zniknął

- **WHEN** magazyn jest zarejestrowany, a jego katalogu nie ma
- **THEN** skill mówi to wprost i nie odtwarza artefaktów w projekcie jako obejścia

### Requirement: Korzeń obowiązuje każdą instrukcję wytwarzającą plik

Korzeń artefaktów MUST obowiązywać wszystkie instrukcje, także te spoza tego narzędzia. Instrukcja, która domyślnie zapisuje plik pomocniczy do drzewa projektu, MUST zapisać go do warsztatu funkcjonalności. Skille tego narzędzia MUST podać docelową ścieżkę, gdy przekazują sterowanie takiej instrukcji. Granica tej gwarancji MUST być nazwana: dla instrukcji wywołanej przez człowieka bezpośrednio, poza skillami tego narzędzia, przekierowanie MUST NOT być przedstawiane jako zapewnione.

#### Scenario: Instrukcja planowania wywołana przez skill procesu

- **WHEN** skill procesu przekazuje sterowanie instrukcji, która wytwarza plik planu
- **THEN** podaje jej ścieżkę w warsztacie funkcjonalności jako miejsce zapisu
- **AND** plik nie powstaje w drzewie projektu

#### Scenario: Instrukcja obca wywołana bezpośrednio przez człowieka

- **WHEN** człowiek wywołuje instrukcję spoza tego narzędzia bez pośrednictwa jego skilli
- **THEN** narzędzie nie twierdzi, że przekierowanie obowiązuje
- **AND** podaje, gdzie dopisać regułę globalnie, jeśli człowiek chce ją mieć wiążącą zawsze

### Requirement: Korzeń jest jawnie powiązany z repozytorium, które obsługuje

Korzeń artefaktów MUST nieść zapis ścieżki korzenia repozytorium, dla którego powstał. Powiązanie MUST być sprawdzane przed każdym użyciem zawartości korzenia. Niezgodność MUST skutkować odmową użycia tej zawartości, bo nazwa katalogu nie jest unikalna. Powiązanie MUST być jedynym sygnałem, po którym mechanizmy globalne rozstrzygają, czy proces jest w danym repozytorium używany.

#### Scenario: Dwa repozytoria o tej samej nazwie katalogu

- **WHEN** człowiek pracuje w drugim repozytorium o nazwie katalogu takiej samej jak pierwsze
- **THEN** niezgodność powiązania jest wykryta i nazwana
- **AND** zawartość korzenia pierwszego projektu nie jest użyta

#### Scenario: Repozytorium bez korzenia artefaktów

- **WHEN** mechanizm globalny uruchamia się w repozytorium, dla którego korzeń nie istnieje
- **THEN** rozstrzyga, że proces nie jest tu używany, i nie blokuje pracy

### Requirement: Harness i hosting są wykrywane w czasie działania

Wariant harnessu MUST być ustalany z tego, które narzędzie wykonuje skill, a hosting z adresu zdalnego repozytorium. Obie wartości MUST być ustalane przy każdym użyciu, a nie czytane z pliku stanu. Wartość nieustalona MUST być nazwana jako nieustalona i MUST NOT być zastąpiona domyślną.

#### Scenario: Wariant z wykonującego harnessu

- **WHEN** skill jest wykonywany w Claude Code
- **THEN** wariant jest ustalony jako Claude i ścieżka Codexa nie jest proponowana jako dostępna
- **AND** nie jest czytany żaden plik stanu w projekcie

#### Scenario: Hosting z adresu zdalnego

- **WHEN** repozytorium ma zdalne wskazujące na GitHub albo GitLab
- **THEN** hosting jest ustalony z tego adresu

#### Scenario: Brak zdalnego albo hosting nierozpoznany

- **WHEN** repozytorium nie ma zdalnego, albo jego adres nie wskazuje na rozpoznawany hosting
- **THEN** skill mówi, że hostingu nie ustalił, i pomija kroki, które od niego zależą
- **AND** NIE zakłada GitHuba jako domyślnego

### Requirement: Bramką jakości jest własna komenda projektu

Bramka jakości MUST być komendą projektu ustaloną przez rozpoznanie, nie plikiem instalowanym przez narzędzie. Źródłem tej komendy MUST być raport rekonesansu. Komenda MUST być ustalana dla projektu, w którym proces działa, a nie przyjmowana z konfiguracji narzędzia.

#### Scenario: Projekt z własnym zestawem testów

- **WHEN** rozpoznanie ustala, że projekt uruchamia testy jedną komendą swojego menedżera zadań
- **THEN** ta komenda jest bramką jakości procesu
- **AND** narzędzie nie wprowadza do projektu własnego pliku bramki

#### Scenario: Projekt ma już własny plik bramki z celem kontrolnym

- **WHEN** projekt ma plik budowania z celem uruchamiającym jego kontrole
- **THEN** bramką jest ten cel
- **AND** narzędzie nie tworzy drugiego pliku ani drugiego celu

### Requirement: Nieustalona bramka blokuje, zamiast przechodzić

Gdy komendy bramki nie da się ustalić, mechanizm kończący turę agenta MUST odmówić z komunikatem mówiącym, czego nie ustalono i jak to podać. Niemożność oceny MUST NOT być traktowana jako zgoda. Odmowa MUST dotyczyć wyłącznie projektów, w których proces jest używany.

#### Scenario: Projekt bez rozpoznanej komendy kontroli

- **WHEN** rozpoznanie nie potrafi ustalić komendy testów, a człowiek prowadzi zmianę procesem
- **THEN** zakończenie tury agenta jest zablokowane z komunikatem o nieustalonej bramce
- **AND** komunikat mówi, jak komendę podać
- **AND** wypchnięcie przez człowieka nie jest blokowane, bo narzędzie nie instaluje hooka gita

#### Scenario: Kontrola przy wypchnięciu poza gwarancją

- **WHEN** człowiek wypycha gałąź, nie włączywszy u siebie kontroli przed wypchnięciem
- **THEN** nieustalona bramka nie blokuje tego wypchnięcia
- **AND** narzędzie nie twierdzi, że je chroniło

#### Scenario: Repozytorium, które nie używa procesu

- **WHEN** mechanizm globalny uruchamia się w repozytorium, w którym nikt nie prowadzi zmiany tym procesem
- **THEN** nie blokuje pracy z powodu braku bramki

### Requirement: Szablony pochodzą z katalogu instalacji narzędzia

Pliki przekazania i dowodów MUST być tworzone z szablonów czytanych z katalogu instalacji narzędzia. Skille MUST NOT wymagać ich kopii w projekcie ani jej oczekiwać. Zmiana szablonu w narzędziu MUST obowiązywać natychmiast w każdym projekcie, bez kroku odświeżenia po stronie projektu.

#### Scenario: Pierwszy plik przekazania w projekcie

- **WHEN** proces tworzy plik przekazania dla nowej zmiany
- **THEN** jego treść pochodzi z szablonu w katalogu instalacji narzędzia
- **AND** w projekcie nie powstaje kopia tego szablonu

#### Scenario: Szablon zmieniony w narzędziu

- **WHEN** szablon zyskuje nowe pole, a projekt nie był od tego czasu dotykany
- **THEN** kolejny plik utworzony w tym projekcie ma to pole
- **AND** żaden krok odświeżenia w projekcie nie jest potrzebny

### Requirement: Reguły procesu obowiązują bez pliku w projekcie, a ich granica jest nazwana

Reguły egzekwowane mechanicznie MUST działać w projekcie bez żadnego pliku narzędzia, bo niosą je mechanizmy zarejestrowane na poziomie instalacji. Reguły instrukcyjne MUST obowiązywać wewnątrz skilli niezależnie od plików projektu. Narzędzie MUST powiedzieć wprost, które reguły przestają obowiązywać poza skillami, gdy człowiek nie doda treści instrukcji do swojego projektu, i MUST NOT twierdzić, że obowiązują wszędzie.

#### Scenario: Projekt bez instrukcji narzędzia

- **WHEN** człowiek używa procesu w projekcie, do którego nie dodał treści instrukcji
- **THEN** reguły mechaniczne i reguły wewnątrz skilli obowiązują
- **AND** raport mówi, że poza skillami reguły instrukcyjne nie obowiązują, i czym to grozi

#### Scenario: Człowiek chce reguł wiążących wszędzie

- **WHEN** człowiek pyta, jak uczynić reguły instrukcyjne wiążącymi także poza skillami
- **THEN** narzędzie podaje treść do wklejenia do pliku instrukcji jego projektu
- **AND** nie zapisuje jej samo

### Requirement: Rozpoznanie raportuje, czego nie zapewniło

Rozpoznanie projektu MUST zakończyć się raportem wymieniającym ustalony wariant, hosting i komendę bramki, wartości nieustalone, oraz bramki, których narzędzie nie zapewnia — w szczególności kontrolę po stronie serwera i szablon opisu zmiany, które hosting czyta wyłącznie z treści repozytorium. Raport MUST NOT przedstawiać kroku ręcznego człowieka jako wykonanego.

#### Scenario: Raport po rozpoznaniu

- **WHEN** rozpoznanie kończy pracę w projekcie
- **THEN** raport wymienia wariant, hosting i komendę bramki albo mówi, czego nie ustalił
- **AND** wymienia kontrolę serwerową i szablon opisu zmiany jako krok człowieka, którego narzędzie nie wykonało

#### Scenario: Projekt zainicjalizowany starą wersją narzędzia

- **WHEN** rozpoznanie napotyka pliki pozostawione przez starszą, instalującą wersję narzędzia
- **THEN** raport wymienia je jako zbędne i mówi, że ich usunięcie jest decyzją człowieka
- **AND** narzędzie ich nie usuwa ani nie modyfikuje
