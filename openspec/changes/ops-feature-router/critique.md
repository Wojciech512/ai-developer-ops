# Critique: ops-feature-router

Krytyk: Codex `gpt-6-astra`, `model_reasoning_effort=high`, wariant `claude-codex`. Data: 2026-11-29. Wejście: proposal.md, specs/**, design.md, tasks.md. Werdykt: **FAIL**.

## critical

1. **BLOCKER — `design.md:50`, `tasks.md:24`: brak etapu bez zgody również przepuszcza wydanie.** Nowe warunki sprawdzają tylko zieloną bramkę i brak BLOCKER-ów w wykonanych etapach. Kontrprzykład: `make check` przechodzi, review nigdy nie uruchomiono, `skipped: none`. Oba warunki są spełnione, mimo że użytkownik niczego nie pominął. Potrzebna jest reguła: każdy wymagany etap ma aktualny wynik pozytywny albo jawne pominięcie z powodem; stan nieznany, przerwany lub brak dowodu zatrzymuje wydanie.

2. **BLOCKER — `specs/workflow-routing/spec.md:33`, `tasks.md:17`: pomijalność wszystkich etapów ignoruje zależności między nimi.** Pominięcie proposal może pozostawić proces bez katalogu zmiany, `handoff.md` i `tasks.md`. Pominięcie ship usuwa jedyny opisany mechanizm przygotowania raportu odstępstw i `scope.txt`. Kolejne etapy nadal wymagają tych produktów. Trzeba określić minimalne artefakty niezależne od pomijalnych etapów oraz zachowanie każdego następnego etapu przy ich braku.

3. **BLOCKER — `tasks.md:29`, `templates/AGENTS.md:9`, `templates/AGENTS.md:25`: router pozostaje sprzeczny z instrukcją projektu.** Plan zmienia nakaz świeżego kontekstu i dodaje zwięzłość, ale pozostawia obowiązkowy początek od proposal oraz DoD wymagające review, weryfikacji specyfikacji i przygotowanej treści PR/MR. Router jednocześnie pozwala pominąć każdy z tych etapów. Zaktualizuj oba egzemplarze `AGENTS.md`, definiując dokładnie dopuszczalne wyjątki, albo ogranicz obietnicę pomijalności.

4. **BLOCKER — `specs/workflow-routing/spec.md:53`, `specs/architecture-discovery/spec.md:27`: raport przed scaleniem nie może zawierać decyzji podejmowanej po scaleniu.** Odświeżenie architektury jest wybierane po archiwizacji, a lista pominięć ma być kompletna w przygotowanym wcześniej PR/MR. Plan nie przewiduje wcześniejszej decyzji ani późniejszego raportu. Trzeba ustalić moment decyzji i zakres gwarancji „widoczne przed scaleniem".

## major

1. **WARN — `proposal.md:12`: TDD ma dwa sprzeczne statusy.** Ta linia czyni TDD rekomendacją, podczas gdy `proposal.md:14`, design i spec ustanawiają twardy obowiązek. Wyjaśnienie historii decyzji w designie nie usuwa sprzecznego wymagania. Popraw proposal.

2. **WARN — `design.md:46`, `design.md:50`: brak reguł zmiany statusu i ważności dowodów.** Nie wiadomo, co zrobić, gdy użytkownik: po niezaliczonym review wpisuje jego pominięcie; wykonuje wcześniej pominięty etap; zmienia kod po pozytywnym review; wznawia przerwany etap. Bez tych reguł wpis `skipped` może ukryć wcześniejszy BLOCKER, a stary PASS może zatwierdzić inną wersję zmiany. Potrzebne są scenariusze przejść oraz zasada, że pominięcie nie unieważnia istniejącego nierozwiązanego ustalenia.

3. **WARN — `design.md:50`, `tasks.md:24`: znika wymaganie `spec PASS` bez określenia zastępstwa.** „Brak BLOCKER-a" nie jest równoważny zaliczeniu każdego etapu. Nie opisano obsługi `FAIL`, błędu narzędzia, niepełnego raportu ani braku werdyktu. Zdefiniuj wynik pozytywny, negatywny i nieznany dla każdej bramki; nie opieraj całości na jednym słowie z formatu review.

4. **WARN — `tasks.md:6`, `specs/workflow-routing/spec.md:73`: samodzielny `ops-execute` nadal zakłada istnienie planu.** Rekomendacja ma wynikać ze stanu `tasks.md`, chociaż skill ma działać bez zmiany OpenSpec. Nie określono źródła zadania przy braku tego pliku ani dostępności poszczególnych trybów. Lokalny skill apply nazywa się `openspec-apply-change` i operuje na zmianie OpenSpec; plan wskazuje `$openspec-apply` bez udokumentowania aliasu. Potrzebna jest macierz: wymagane wejścia, dostępne narzędzia, dopuszczalne tryby i zachowanie przy brakach.

5. **WARN — `design.md:40`, `tasks.md:17`: delegowanie do `ops-execute` ma nieokreślony kontrakt.** Design opisuje go jako wywoływany wyłącznie jawnie, gdy ktoś go nazwie, a router ma uruchamiać go jako własny etap. Nie wiadomo, czy wybór implementacji jest jednocześnie wywołaniem skilla, czy użytkownik musi podać kolejną komendę. Nie wiadomo też, czy router i `ops-execute` pytają o ten sam wybór dwukrotnie. Opisz jednego właściciela pytania i sposób przekazania już wybranej opcji.

6. **WARN — `specs/workflow-routing/spec.md:57`, `proposal.md:18`: pominięcia podetapów review mogą nie trafić do raportu.** Spec używa pominiętego security jako przykładu, ale zapis pominięć należy do routera, a `ops-review --no-security` pozostaje bez zmian funkcjonalnych. Kto zapisuje tę decyzję do `handoff.md`, zwłaszcza przy samodzielnym wywołaniu review? Ustal katalog identyfikatorów etapów i odpowiedzialność za rejestrowanie pominięć podetapów.

7. **WARN — `design.md:70`, `tasks.md:16`, `tasks.md:22`: kryteria testowe obiecują więcej niż sprawdzają.** Obecność słów „rekomendacja", `skipped` i nazw trybów nie sprawdza zatrzymania przed wyborem ani rozróżnienia braku review od jego świadomego pominięcia. Instrukcje są tutaj produktem, więc testy treści mają sens, ale nie zastępują scenariuszy działania procesu. Dodaj powtarzalne przypadki wejście–oczekiwana decyzja–oczekiwane artefakty, szczególnie dla stanów negatywnych, oraz sposób ich oceny w obu harnessach.

8. **WARN — `tasks.md:43`: wskazany smoke test nie potwierdza nowych wymagań.** Obecny `tests/e2e_smoke.sh` sprawdza instalację, idempotencję i wcześniejsze zabezpieczenia; nie sprawdza trzech nowych treści. Usuwa też repozytorium tymczasowe przy wyjściu. Samo `make e2e` nie daje deklarowanego dowodu. Dodaj zadanie rozszerzenia testu oraz przypadek GitLaba, skoro zmieniany jest również szablon MR.

9. **WARN — `tasks.md:5`, `tasks.md:17`: jednostki pracy nie odpowiadają deklarowanemu procesowi.** Osobne checkboxy na czerwone testy i późniejszą implementację pozostawiają ukończone zadanie z czerwoną bramką, podczas gdy obecny `ops-feature` wymaga zielonego `make check` po każdym zadaniu. Z kolei 3.2 obejmuje cały router: osiem etapów, zgody, pominięcia, delegację i wznowienia, bez rozstrzygniętych kontraktów. Połącz test i implementację w pionowe zadania; rozdziel router według zachowań, nie według rodzaju pliku.

10. **WARN — `design.md:84`: migracja pomija istniejące instrukcje i szablony użytkowników.** `init.sh` zachowuje istniejące `AGENTS.md` i szablony PR/MR. Nowe skille mogą więc działać pod starym nakazem świeżego kontekstu i ze starym szablonem bez sekcji pominięć. Obsługa braku `skipped` tego nie rozwiązuje. Dodaj procedurę wykrycia i zgłoszenia wymaganej aktualizacji oraz obowiązek dopisania raportu odstępstw nawet bez odpowiedniego placeholdera.

## minor

1. **NOTE — `specs/architecture-discovery/spec.md:22`: scenariusze mają nakładające się warunki i przeciwne wyniki.** „Zmiana zarchiwizowana" bezwarunkowo wymaga wywołania refresh, a następny scenariusz przy tym samym zdarzeniu pozwala go nie wywołać. Dodaj do pierwszego warunek braku pominięcia.

2. **NOTE — `design.md:29`: opis istniejących zabezpieczeń jest nieprawdziwy.** Zakaz operacji zdalnych nie jest jedyną bramką mechaniczną: `scripts/stop-gate.sh` blokuje zakończenie przy niezaliczonym `make check`, działa też pre-push. Rozróżnij brak nowych hooków od braku innych istniejących bramek.

3. **NOTE — `specs/workflow-routing/spec.md:44`: jednokrotne pytanie o powód nie definiuje dalszego zachowania.** Co po ponownej odmowie, pustej odpowiedzi lub przerwaniu rozmowy? Określ, że etap pozostaje nierozstrzygnięty, zamiast pozwalać agentowi dopisać własny powód lub przejść dalej.

## open questions

- **`specs/workflow-routing/spec.md:33`:** Czy „każdy etap" obejmuje bramkę jakości, zatwierdzenie planu i oczekiwanie na faktyczne scalenie? Które warunki są niepomijalnymi warunkami przejścia?
- **`specs/workflow-routing/spec.md:78`:** Czy tryb ręczny zatrzymuje również router po wykonaniu pojedynczego polecenia? Jak człowiek sygnalizuje zakończenie implementacji i zgodę na następny etap?
- **`design.md:64`:** Jak wykrywana będzie dostępność mechanizmu wyboru w bieżącej sesji i trybie harnessu? Co następuje po anulowaniu formularza albo braku odpowiedzi?
- **`design.md:70`:** Czy zachowany krok 8 nadal automatycznie pomija refresh przy brakującym `scope.txt`? Jeśli tak, jak pogodzić to z zakazem pominięcia z inicjatywy agenta?

## Uwaga o środowisku krytyka

Próba uruchomienia `make check` przez krytyka zakończyła się ograniczeniem jego sandboksu do odczytu, nie wynikiem weryfikacji planu — to artefakt środowiska, nie ustalenie o zmianie:

```text
[Errno 1] Operation not permitted: 'scripts/__pycache__/render_arch.cpython-313.pyc.4429097520'
invalid Python: scripts/render_arch.py
make: *** [typecheck] Error 1
```
