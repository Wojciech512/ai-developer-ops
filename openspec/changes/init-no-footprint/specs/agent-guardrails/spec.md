# Spec Delta

## ADDED Requirements

### Requirement: Bramka jakości odmawia, gdy nie potrafi się uruchomić

Mechanizm kończący turę agenta SHALL uruchomić bramkę jakości ustaloną dla danego projektu i SHALL odmówić zakończenia, gdy bramka jest czerwona. Gdy komendy bramki nie da się ustalić, mechanizm SHALL odmówić z komunikatem mówiącym, czego nie ustalono — niemożność oceny SHALL NOT być traktowana jako zgoda. Mechanizm SHALL NOT wymagać w projekcie pliku bramki wnoszonego przez narzędzie.

#### Scenario: Bramka ustalona i czerwona

- **WHEN** komenda kontroli projektu jest znana, a jej uruchomienie kończy się niezerowym kodem
- **THEN** zakończenie tury jest zablokowane, a komunikat wskazuje przyczynę
- **AND** komunikat nie proponuje wyłączenia ani pominięcia testów

#### Scenario: Bramka nieustalona w projekcie prowadzonym procesem

- **WHEN** komendy kontroli nie udało się ustalić, a proces jest w tym repozytorium używany
- **THEN** zakończenie tury jest zablokowane z komunikatem o nieustalonej bramce
- **AND** komunikat mówi, jak komendę podać

#### Scenario: Projekt bez pliku bramki od narzędzia

- **WHEN** projekt nie zawiera żadnego pliku bramki wnoszonego przez narzędzie, a ma własną komendę kontroli
- **THEN** bramką jest ta komenda
- **AND** brak pliku narzędzia SHALL NOT być zgłaszany jako brak bramki

### Requirement: Zakres odmowy rozstrzyga powiązanie korzenia artefaktów

Mechanizm uruchamiany globalnie SHALL rozstrzygać, czy proces jest w danym repozytorium używany, wyłącznie po istnieniu korzenia artefaktów powiązanego z tym repozytorium. Brak korzenia SHALL skutkować przepuszczeniem, bo mechanizm działa w każdym repozytorium na maszynie i bezwarunkowa odmowa blokowałaby pracę niezwiązaną z procesem. Niezgodne powiązanie SHALL być traktowane jak brak korzenia, nigdy jak zgoda na użycie cudzej komendy.

#### Scenario: Cudze repozytorium bez korzenia artefaktów

- **WHEN** mechanizm globalny uruchamia się w repozytorium, dla którego korzeń nie istnieje
- **THEN** przepuszcza, bez względu na to, czy repozytorium ma jakąkolwiek komendę kontroli

#### Scenario: Korzeń powiązany z innym repozytorium

- **WHEN** korzeń o tej nazwie istnieje, ale wskazuje inną ścieżkę repozytorium
- **THEN** mechanizm zachowuje się jak przy braku korzenia i przepuszcza
- **AND** SHALL NOT uruchomić komendy zapisanej dla tamtego projektu

#### Scenario: Korzeń usunięty w trakcie pracy

- **WHEN** korzeń istniał, a zniknął między uruchomieniami mechanizmu
- **THEN** mechanizm przepuszcza i mówi, że stan procesu dla tego repozytorium przestał istnieć
- **AND** NIE odtwarza go, żeby odzyskać bramkę

### Requirement: Kontrola przy wypchnięciu jest opcją człowieka, nie obietnicą narzędzia

Narzędzie SHALL NOT instalować w projekcie hooka gita ani zmieniać jego konfiguracji, bo oba są śladem w repozytorium. Kontrola jakości przy wypchnięciu SHALL być przedstawiona jako opcja: raport SHALL podać dokładną komendę, którą człowiek może ją u siebie włączyć. Specyfikacja SHALL NOT twierdzić, że kontrola przy wypchnięciu obowiązuje, dopóki człowiek jej nie włączy.

#### Scenario: Projekt bez włączonej kontroli przy wypchnięciu

- **WHEN** człowiek wypycha gałąź w projekcie, w którym nie włączył hooka
- **THEN** żadna lokalna kontrola nie uruchamia się i narzędzie tego nie udaje
- **AND** raport mówi o kontroli po stronie serwera wyłącznie wtedy, gdy stwierdził jej konfigurację w repozytorium; w przeciwnym razie mówi, że nie ma żadnej

#### Scenario: Człowiek chce kontrolę przy wypchnięciu

- **WHEN** człowiek pyta, jak mieć bramkę przed wypchnięciem
- **THEN** raport podaje komendę do uruchomienia u siebie i mówi, że jest to zmiana w konfiguracji jego repozytorium
- **AND** narzędzie jej nie wykonuje

#### Scenario: Gwarancje w harnessie bez hooków

- **WHEN** proces działa w narzędziu, w którym mechanizmy hooków nie obowiązują
- **THEN** egzekwowanie bramki jest instrukcyjne i specyfikacja mówi to wprost
- **AND** globalna instalacja agentów tego harnessu SHALL NOT być przedstawiana jako równoważna hookowi

## MODIFIED Requirements

### Requirement: Zakaz jest udokumentowany dla wariantu bez hooków

Zakaz operacji przenoszących kod na zdalne MUST być obecny w instrukcjach czytanych natywnie przez agenta, który nie korzysta z mechanizmu hooków, oraz w treści instrukcji oferowanej człowiekowi do jego projektu. Dla wariantu bez hooków egzekwowanie jest instrukcyjne, nie mechaniczne, i spec MUST NOT twierdzić inaczej. Narzędzie MUST NOT dopisywać tej treści ani wpisów uprawnień do projektu człowieka — brak jej u niego MUST NOT być traktowany jako błąd, lecz jako nazwana granica gwarancji.

#### Scenario: Wariant bez wsparcia hooków

- **WHEN** agent działa w narzędziu, w którym hooki nie obowiązują
- **THEN** zakaz jest obecny w instrukcjach skilli tego narzędzia, które agent czyta
- **AND** obejmuje dowolne zdalne, nie tylko `origin`, oraz PR/MR i release'y

#### Scenario: Nowy projekt po inicjalizacji

- **WHEN** człowiek zaczyna pracę procesem w nowym projekcie, w którym nie ma już żadnego kroku inicjalizacji
- **THEN** zakaz obowiązuje mechanicznie przez hook zarejestrowany na poziomie instalacji narzędzia, bez żadnego wpisu w tym projekcie
- **AND** narzędzie NIE dopisuje zakazu ani uprawnień do plików tego projektu

#### Scenario: Człowiek chce zakazu w instrukcjach swojego projektu

- **WHEN** człowiek chce mieć ten zakaz także w instrukcjach czytanych poza skillami narzędzia
- **THEN** raport podaje treść do wklejenia
- **AND** narzędzie jej nie zapisuje

