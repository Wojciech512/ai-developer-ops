# Spec Delta

## MODIFIED Requirements

### Requirement: Skill wydania przygotowuje wydanie, ale go nie wykonuje

Skill odpowiedzialny za wydanie zmiany MUST NOT sam pushować ani otwierać PR/MR. MUST sprawdzić warunki wstępne, przygotować commit oraz wypełnioną treść PR/MR w pliku w katalogu zmiany, a następnie podać człowiekowi komendy do uruchomienia. Definicja ukończenia pracy agenta MUST kończyć się na tym, co agent może zrobić sam. Warunkiem wstępnym MUST być to, że każdy wymagany etap ma aktualny wynik pozytywny albo jawne pominięcie z powodem.

#### Scenario: Warunki wstępne spełnione

- **WHEN** człowiek uruchamia skill wydania dla zmiany z zieloną bramką i review bez BLOCKER-a
- **THEN** skill przygotowuje treść PR/MR w pliku w katalogu zmiany
- **AND** nie wykonuje żadnej operacji przenoszącej kod na zdalne
- **AND** wypisuje komendy, które człowiek ma uruchomić

#### Scenario: Niespełnione warunki wstępne

- **WHEN** człowiek uruchamia skill wydania, a bramka nie jest zielona albo review ma nierozwiązany BLOCKER
- **THEN** skill zatrzymuje się i raportuje, czego brakuje, bez przygotowywania wydania

#### Scenario: Etap pominięty świadomie przez człowieka

- **WHEN** człowiek uruchamia skill wydania dla zmiany, w której etap review został pominięty z zapisanym powodem, a bramka jakości jest zielona
- **THEN** skill przygotowuje wydanie, bo pominięcie z powodem jest rozstrzygnięciem etapu
- **AND** treść PR/MR wymienia pominięty etap wraz z powodem

#### Scenario: Etap w stanie nieznanym

- **WHEN** człowiek uruchamia skill wydania dla zmiany, w której review nigdy nie został uruchomiony i nie ma zapisu jego pominięcia
- **THEN** skill zatrzymuje się, bo brak etapu nie jest tym samym co etap zaliczony
- **AND** raportuje, które etapy pozostają nierozstrzygnięte

#### Scenario: Werdykt nieaktualny wobec kodu

- **WHEN** etap zakończył się wynikiem pozytywnym, a następnie zmieniono kod zmiany
- **THEN** skill traktuje ten werdykt jako nieaktualny i zatrzymuje wydanie
- **AND** mówi, który etap wymaga ponownego uruchomienia

#### Scenario: Etap wykonany, ale niezaliczony, przy innym etapie pominiętym

- **WHEN** człowiek pominął etap security, a wykonany review zostawił nierozwiązany BLOCKER
- **THEN** skill zatrzymuje się z powodu BLOCKER-a
- **AND** pominięcie etapu security nie jest traktowane jako powód zatrzymania

#### Scenario: Ponowne uruchomienie przy istniejącej treści PR/MR

- **WHEN** człowiek uruchamia skill wydania, a plik z treścią PR/MR już istnieje z poprzedniego przebiegu
- **THEN** skill nadpisuje go aktualną treścią i mówi, że to zrobił, zamiast kończyć się błędem
