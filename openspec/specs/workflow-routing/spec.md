# workflow-routing Specification

## Purpose
Określa, jak zmiana jest prowadzona przez etapy procesu: kto wybiera tryb pracy na każdym etapie, jaki stan wyniku ma każdy etap, jak zapisywane jest świadome pominięcie i w którym momencie odstępstwa od pełnego przebiegu stają się widoczne dla człowieka przed scaleniem.

## Requirements

### Requirement: Każdy etap zaczyna się rekomendacją i wyborem człowieka

Skill prowadzący zmianę MUST na wejściu w każdy etap podać dokładnie jedną rekomendację wraz z przesłanką wziętą ze stanu zmiany, wypisać dostępne alternatywy i zatrzymać się do czasu wyboru człowieka. Skill MUST NOT rozpocząć etapu w trybie, którego człowiek nie wskazał.

#### Scenario: Wejście w etap implementacji

- **WHEN** człowiek dochodzi do etapu implementacji zmiany, której `tasks.md` zawiera zadania niezależne od siebie
- **THEN** skill rekomenduje tryb z izolowanym kontekstem na zadanie i podaje jako przesłankę niezależność zadań
- **AND** wypisuje pozostałe tryby wykonania
- **AND** czeka na wybór, nie uruchamiając żadnego z nich

#### Scenario: Człowiek prosi o rekomendację

- **WHEN** człowiek w odpowiedzi na przystanek wybiera rekomendację bez wskazania wariantu
- **THEN** skill uruchamia etap w trybie, który rekomendował

#### Scenario: Człowiek wskazuje tryb inny niż rekomendowany

- **WHEN** człowiek wybiera alternatywę zamiast rekomendacji
- **THEN** skill uruchamia etap w wybranym trybie
- **AND** nie ponawia rekomendacji ani nie żąda uzasadnienia

### Requirement: Etapy mają stały katalog identyfikatorów

Proces MUST posługiwać się stałym katalogiem identyfikatorów etapów, bo zapis pominięcia i raport odstępstw wskazują etap nazwą. Identyfikatorami są: `proposal`, `critique`, `plan`, `implement`, `verify`, `review`, `ship`, `archive-refresh`. Podetapy review MUST być zapisywane jako `review/<podetap>` z identyfikatorami `spec`, `correctness`, `security`, `cross`.

#### Scenario: Zapis pominięcia podetapu review

- **WHEN** człowiek uruchamia review z wyłączonym etapem bezpieczeństwa
- **THEN** pominięcie jest zapisane jako `review/security` z powodem
- **AND** zapis wykonuje ten, kto review uruchomił, także gdy review był wywołany samodzielnie, poza prowadzeniem zmiany

#### Scenario: Pominięcie nazwane identyfikatorem spoza katalogu

- **WHEN** powstaje zapis pominięcia z nazwą, której nie ma w katalogu
- **THEN** jest to traktowane jako brak zapisu, a etap pozostaje w stanie nieznanym

### Requirement: Etap wolno pominąć poza trzema wyjątkami niepomijalnymi

Człowiek MUST mieć możliwość pominięcia etapu. Niepomijalne MUST pozostać: `proposal`, bo tworzy katalog zmiany oraz pliki przekazania i planu, w których zapisywane są pominięcia; `ship`, bo produkuje zapis zakresu zmiany i raport odstępstw; oraz zielona bramka jakości, bo pilnuje jej mechanizm kończący turę. Skill MUST NOT pominąć etapu z własnej inicjatywy ani zaproponować pominięcia.

#### Scenario: Pominięcie etapu krytyki

- **WHEN** człowiek na przystanku etapu `critique` mówi, że go pomija, i podaje powód
- **THEN** w pliku przekazania zmiany powstaje wpis `critique` z tym powodem
- **AND** proces przechodzi do następnego etapu

#### Scenario: Próba pominięcia etapu niepomijalnego

- **WHEN** człowiek chce pominąć `proposal`, `ship` albo zieloną bramkę jakości
- **THEN** skill mówi, czego ten etap dostarcza pozostałym etapom, i nie pomija go
- **AND** NIE zapisuje pominięcia, bo etap nie został pominięty

#### Scenario: Skill nie namawia do skrótów

- **WHEN** zmiana jest mała, a pełny przebieg wydaje się nieproporcjonalny
- **THEN** skill wykonuje kolejne etapy i NIE proponuje pominięcia żadnego z nich

### Requirement: Pominięcie bez powodu nie jest pominięciem

Zapis pominięcia MUST zawierać powód podany przez człowieka. Gdy powód nie zostanie podany, etap MUST pozostać w stanie nieznanym, a skill MUST NOT wpisać powodu własnego ani uznać etapu za rozstrzygnięty. Stan nieznany MUST blokować przygotowanie wydania na tych samych zasadach, co wynik negatywny.

#### Scenario: Człowiek nie podaje powodu

- **WHEN** człowiek pomija etap i na jedno dopytanie nie podaje powodu
- **THEN** etap pozostaje w stanie nieznanym
- **AND** skill mówi, że wydanie będzie zablokowane do czasu rozstrzygnięcia tego etapu

#### Scenario: Rozmowa przerwana w trakcie przystanku

- **WHEN** rozmowa kończy się na przystanku, bez wyboru i bez powodu
- **THEN** etap pozostaje w stanie nieznanym, a nie pominiętym

### Requirement: Każdy etap ma jeden z czterech stanów, a pominięcie niczego nie unieważnia

Etap MUST być w jednym ze stanów: zaliczony z aktualnym dowodem, niezaliczony, pominięty z powodem, nieznany. Werdykt MUST być uznany za nieaktualny, gdy kod zmienił się po jego wydaniu. Zapis pominięcia MUST NOT usuwać ani przesłaniać nierozwiązanego ustalenia z wcześniejszego uruchomienia tego etapu.

#### Scenario: Pominięcie wpisane po niezaliczonym review

- **WHEN** review zostawił nierozwiązany BLOCKER, a człowiek następnie wpisuje pominięcie tego etapu
- **THEN** etap pozostaje niezaliczony, bo istniejące ustalenie nie znika
- **AND** skill mówi, że BLOCKER trzeba rozwiązać albo jawnie odrzucić, a nie pominąć etap

#### Scenario: Etap wcześniej pominięty zostaje wykonany

- **WHEN** człowiek uruchamia etap, który wcześniej pominął
- **THEN** wynik etapu zastępuje zapis pominięcia
- **AND** raport odstępstw przestaje wymieniać ten etap

#### Scenario: Kod zmieniony po pozytywnym werdykcie

- **WHEN** etap zakończył się wynikiem pozytywnym, a potem zmieniono kod zmiany
- **THEN** werdykt jest traktowany jako nieaktualny, czyli stan etapu wraca do nieznanego
- **AND** przygotowanie wydania jest zablokowane do ponownego uruchomienia tego etapu

#### Scenario: Etap przerwany w połowie

- **WHEN** etap został uruchomiony, ale nie dał werdyktu
- **THEN** stan etapu jest nieznany, a nie zaliczony

### Requirement: Odstępstwa od pełnego przebiegu są widoczne przed scaleniem

Skill przygotowujący wydanie MUST przenieść listę pominiętych etapów z pliku przekazania do przygotowanej treści PR/MR, podając identyfikator i powód każdego. Gdy nie pominięto żadnego etapu, treść PR/MR MUST stwierdzać to wprost. Decyzja o pominięciu etapu `archive-refresh` MUST zostać podjęta przed przygotowaniem wydania, bo inaczej lista byłaby niekompletna w chwili czytania.

#### Scenario: Wydanie zmiany z pominiętym etapem

- **WHEN** człowiek uruchamia skill wydania dla zmiany, w której pominięto `security`
- **THEN** przygotowana treść PR/MR wymienia ten identyfikator wraz z powodem
- **AND** pozostałe etapy są raportowane ze swoimi werdyktami

#### Scenario: Wydanie zmiany bez odstępstw

- **WHEN** człowiek uruchamia skill wydania dla zmiany, w której wykonano wszystkie etapy
- **THEN** treść PR/MR stwierdza, że żadnego etapu nie pominięto

#### Scenario: Decyzja o odświeżeniu architektury

- **WHEN** skill wydania przygotowuje wydanie, a decyzja o etapie `archive-refresh` nie została jeszcze podjęta
- **THEN** skill pyta o nią przed zapisaniem treści PR/MR
- **AND** zapisany raport odstępstw zawiera tę decyzję

#### Scenario: Szablon PR/MR bez miejsca na odstępstwa

- **WHEN** projekt ma starszy szablon PR/MR, bez przygotowanej linii na pominięte bramki
- **THEN** raport odstępstw jest dopisany mimo braku placeholdera
- **AND** skill zgłasza człowiekowi, że szablon projektu wymaga odświeżenia

### Requirement: Wybór trybu wykonania jest osobną jednostką z jednym właścicielem pytania

Wybór trybu implementacji MUST być realizowany przez skill wywoływalny niezależnie od skilla prowadzącego zmianę. Ten skill MUST być jedynym miejscem, które o tryb pyta; skill prowadzący zmianę MUST przekazać mu sterowanie na etapie implementacji i MUST NOT pytać o tryb samodzielnie. Raz wybrany tryb MUST zostać przekazany bez powtarzania pytania.

#### Scenario: Router wchodzi w etap implementacji

- **WHEN** skill prowadzący zmianę dochodzi do etapu implementacji
- **THEN** przekazuje sterowanie skillowi wyboru trybu, bez wymagania od człowieka osobnej komendy
- **AND** człowiek jest pytany o tryb dokładnie raz

#### Scenario: Wywołanie przy fiksie buga poza procesem zmiany

- **WHEN** człowiek wywołuje skill wyboru trybu, nie prowadząc zmiany OpenSpec
- **THEN** skill przyjmuje zadanie z polecenia człowieka, nie wymagając istnienia katalogu zmiany ani pliku planu
- **AND** rekomendacja opiera się na tym, co człowiek opisał, bo nie ma pliku planu do odczytania

#### Scenario: Tryb niedostępny w tym harnessie

- **WHEN** wybrany tryb opiera się na mechanizmie, którego bieżący harness nie ma
- **THEN** skill mówi to wprost i podaje tryby dostępne
- **AND** NIE udaje, że uruchamia tryb niedostępny

#### Scenario: Tryb ręczny

- **WHEN** człowiek wybiera tryb ręczny
- **THEN** agent wykonuje wyłącznie polecenie, o które człowiek właśnie poprosił
- **AND** NIE przechodzi samodzielnie do następnego zadania z planu
- **AND** przejście do następnego etapu procesu wymaga wypowiedzi człowieka

### Requirement: Izolacja pracy jest rekomendacją, a reguła testów pozostaje wiążąca

Izolacja pracy w osobnym drzewie roboczym MUST być przedstawiana jako rekomendacja z nazwanym zyskiem i kosztem, nie jako warunek rozpoczęcia implementacji. Reguła pisania testu przed implementacją MUST obowiązywać w każdym trybie wykonania, bo niesie ją instrukcja projektu, a nie wybrany tryb.

#### Scenario: Praca nad jedną zmianą bez izolacji

- **WHEN** człowiek odrzuca izolację w osobnym drzewie roboczym, bo prowadzi tylko jedną zmianę
- **THEN** implementacja startuje w bieżącym drzewie
- **AND** skill nie blokuje etapu z powodu braku izolacji

#### Scenario: Test przed implementacją w trybie ręcznym

- **WHEN** implementacja idzie w trybie ręcznym
- **THEN** reguła testu przed implementacją nadal obowiązuje
- **AND** skill NIE przedstawia jej jako wyboru człowieka

### Requirement: Wypowiedź agenta prowadzi wynikiem i jest oszczędna

Agent MUST otwierać wypowiedź rezultatem albo pytaniem, nie opisem wykonanego procesu, i MUST pominąć szczegóły, które nie zmieniają decyzji człowieka. Objętość MUST wynikać z wyboru treści, nie ze skracania zdań do skrótów i strzałek. Raport dłuższy niż kilka zdań MUST być uzasadniony liczbą ustaleń, a nie potrzebą pokazania przebiegu pracy.

#### Scenario: Zakończenie etapu bez ustaleń wymagających omówienia

- **WHEN** etap kończy się bez znalezionych problemów
- **THEN** agent podaje wynik i następny krok w kilku zdaniach
- **AND** NIE wypisuje listy wykonanych czynności ani przeczytanych plików

#### Scenario: Etap z wieloma ustaleniami

- **WHEN** etap przynosi kilka ustaleń zmieniających decyzję człowieka
- **THEN** agent wymienia je wszystkie, bo objętość wynika z liczby ustaleń
- **AND** nadal otwiera wypowiedź wynikiem, nie opisem przebiegu

#### Scenario: Pytanie proste

- **WHEN** człowiek zadaje pytanie, na które odpowiedź jest jednozdaniowa
- **THEN** agent odpowiada prozą bez nagłówków, tabel i sekcji

### Requirement: Każdy przystanek podaje gotowe warianty odpowiedzi

Skill zatrzymujący się na decyzji człowieka MUST podać warianty odpowiedzi natywnym mechanizmem wyboru harnessu, z rekomendacją oznaczoną jako pierwsza. Skill MUST NOT opisywać możliwości wyłącznie prozą, zostawiając człowiekowi sformułowanie odpowiedzi. Każdy wariant MUST nieść konsekwencję swojego wyboru, nie tylko nazwę.

#### Scenario: Przystanek na etapie procesu

- **WHEN** skill dochodzi do decyzji należącej do człowieka
- **THEN** warianty są podane mechanizmem wyboru harnessu jako lista do kliknięcia
- **AND** rekomendacja jest pierwsza i oznaczona
- **AND** każdy wariant mówi, co się stanie po jego wybraniu

#### Scenario: Decyzja o jednej sensownej odpowiedzi

- **WHEN** istnieje tylko jedna rozsądna droga, bo pozostałe wyklucza stan repozytorium
- **THEN** skill mówi to wprost z uzasadnieniem i nie buduje sztucznej listy wariantów

#### Scenario: Wybór anulowany albo bez odpowiedzi

- **WHEN** człowiek zamyka listę wariantów bez wyboru
- **THEN** etap pozostaje nierozpoczęty, a jego stan nieznany
- **AND** skill NIE wybiera rekomendacji za człowieka

#### Scenario: Harness bez mechanizmu wyboru

- **WHEN** skill działa w narzędziu, które nie ma mechanizmu wyboru wariantów
- **THEN** warianty są podane jako krótka lista numerowana w tekście
- **AND** treść wariantów pozostaje ta sama, co w liście klikalnej
