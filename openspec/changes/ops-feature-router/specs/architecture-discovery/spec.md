# Spec Delta

## MODIFIED Requirements

### Requirement: Rekonesans jest wywoływany przez init i po scaleniu zmiany

Skill `init` SHALL wywołać `ops-discover` w miejsce własnego kroku rekonesansu i SHALL pozyskać z jego raportu komendy uruchomienia, budowania, testów i lintu. Skill `ops-feature` SHALL po archiwizacji zmiany wywołać `ops-discover --refresh` z zapisanym zakresem tej zmiany, chyba że człowiek pominął etap `archive-refresh` decyzją podjętą przed przygotowaniem wydania — wtedy SHALL NOT wywołać odświeżenia, a pominięcie SHALL być już zapisane z powodem.

#### Scenario: Inicjalizacja repozytorium

- **WHEN** `init` dochodzi do kroku rekonesansu
- **THEN** wywołuje `ops-discover` i nie zawiera własnego opisu rekonesansu
- **AND** komendy do wypełnienia celów `Makefile` pochodzą z raportu `ops-discover`

#### Scenario: Istniejący Makefile projektu nie dostał nowych celów

- **WHEN** `init` zachował istniejący `Makefile` zamiast skopiować szablon
- **THEN** raport dla człowieka wymienia cele renderu i bramki zgodności do dopisania ręcznie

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
