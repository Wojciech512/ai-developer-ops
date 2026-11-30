# Tasks

Każde zadanie zawiera własny test i własną implementację, bo `make check` musi być zielone na koniec zadania — osobny checkbox na czerwony test zostawiałby zadanie ukończone przy czerwonej bramce.

## 1. Weryfikacja założeń

- [x] 1.1 Ustal rzeczywistą nazwę skilla apply OpenSpec w Codeksie (dotychczasowy `ops-feature` wpisuje `$openspec-apply`, lokalny skill Claude nosi nazwę `openspec-apply-change`). Weryfikacja: zapisz ustaloną nazwę i jej źródło w `evidence.md`; jeśli nie da się jej potwierdzić, zapisz to i używaj w skillach opisu roli zamiast nazwy własnej.

## 2. ops-execute — wybór trybu wykonania

- [x] 2.1 Utwórz `skills/ops-execute/SKILL.md` z frontmatterem (`name`, `description`, `disable-model-invocation: true`, `argument-hint`), czterema trybami, izolacją jako rekomendacją i regułą testu przed implementacją jako wiążącą; równolegle dopisz test czytający ten plik na obecność czterech trybów i ścieżki Codexa. Weryfikacja: `python3 -m unittest tests.test_render_arch -k ops_execute` zielone, `make check` zielone.
- [x] 2.2 Dopisz do `ops-execute` macierz wejść (z katalogiem zmiany i bez), regułę jednego właściciela pytania o tryb oraz nazwanie trybu niedostępnego w danym harnessie; dołóż test na te trzy elementy. Weryfikacja: testy zielone; plik nie wymaga istnienia `tasks.md` do działania.

## 3. Stan etapu i ślad pominięcia

- [x] 3.1 Dodaj pole `skipped: none` do `templates/handoff.md`, odśwież kopię `.aidevops/templates/handoff.md` i dopisz test na obecność pola w obu plikach. Weryfikacja: `python3 -m unittest tests.test_render_arch -k handoff` zielone.
- [x] 3.2 Dodaj do `templates/evidence.md` pole `sha:` przy każdym werdykcie, odśwież kopię i dopisz test. Weryfikacja: testy zielone, szablon zawiera `sha:` w każdej sekcji werdyktu.
- [x] 3.3 Dopisz testy scenariuszowe na modelu stanów, operujące na przygotowanych w teście plikach `handoff.md` i `evidence.md`: etap nieznany blokuje wydanie, pominięcie po BLOCKER-ze nie zmienia stanu na pominięty, werdykt bez `sha` jest nieznany, identyfikator etapu spoza katalogu to brak zapisu. Weryfikacja: `python3 -m unittest tests.test_render_arch -k StageState` oraz `-k ReleaseDecision` zielone (wzorzec `-k` jest wrażliwy na wielkość liter, `stage_state` nie matchuje nic).

## 4. ops-feature jako router

- [x] 4.1 Przepisz w `skills/ops-feature/SKILL.md` etapy 1–3 na przystanki z rekomendacją, przesłanką i alternatywami, zachowując trzy bramki ludzkie; dopisz test na obecność rekomendacji i alternatyw oraz na zatrzymanie przed wyborem. Weryfikacja: testy zielone, `make check` zielone.
- [x] 4.2 Dopisz do routera katalog identyfikatorów etapów, regułę zapisu pominięcia z powodem, trzy etapy niepomijalne i zakaz proponowania pominięcia przez agenta; dołóż testy na każdy z tych czterech elementów. Weryfikacja: testy zielone.
- [x] 4.3 Zamień etap 4 na przekazanie sterowania do `ops-execute` bez osobnej komendy człowieka i bez powtarzania pytania o tryb; dopisz test na delegację i na brak pytania o tryb w routerze. Weryfikacja: testy zielone.
- [x] 4.4 Zaktualizuj etap 8 routera: odświeżenie wykonuje się, gdy `archive-refresh` nie został pominięty, a brak `scope.txt` jest niewykonalnością, nie pominięciem. Zachowaj ciągi `ops-discover --refresh --scope`, `scope.txt`, `YYYY-MM-DD`, `docs(architecture): refresh after`, `working tree is clean` i nie wprowadzaj `merge-base`. Weryfikacja: `python3 -m unittest tests.test_render_arch -k ops_feature` zielone bez edycji trzech istniejących testów.

## 5. ops-ship — warunki wstępne i raport odstępstw

- [x] 5.1 Dodaj linię `Pominięte bramki:` do sekcji `## Dowody` w `templates/pull_request_template.md` i `templates/merge_request_template.md`, odśwież `.github/pull_request_template.md` i dopisz test na obecność linii we wszystkich trzech plikach. Weryfikacja: testy zielone.
- [x] 5.2 Przepisz warunki wstępne w `skills/ops-ship/SKILL.md` na model stanów: każdy wymagany etap zaliczony z aktualnym dowodem albo pominięty z powodem; stan nieznany, niezaliczony i nieaktualny werdykt zatrzymują wydanie. Dopisz testy na te cztery przypadki. Weryfikacja: testy zielone.
- [x] 5.3 Dopisz do `ops-ship` sprawdzenie aktualności werdyktu przez `git diff --quiet <sha> HEAD` z wyłączeniem `openspec/changes/<id>/`, pytanie o decyzję `archive-refresh` przed zapisem `pr-body.md` oraz dopisanie raportu odstępstw także przy starszym szablonie bez placeholdera; dołóż testy na te trzy elementy. Weryfikacja: testy zielone.

## 6. Instrukcje projektu

- [x] 6.1 Usuń z linii procesu w `templates/AGENTS.md` nakaz jednego świeżego kontekstu na zadanie, zostawiając regułę TDD, odśwież kopię `AGENTS.md` i dopisz test na brak nakazu oraz obecność TDD. Weryfikacja: testy zielone, `test_agents_template_stays_within_its_budget` zielone.
- [x] 6.2 Dodaj do Definition of Done w `templates/AGENTS.md` klauzulę, że punkt spełnia także etap pominięty z zapisanym powodem, odśwież kopię i dopisz test. Weryfikacja: testy zielone, budżet pliku nienaruszony.
- [x] 6.3 Dodaj regułę zwięzłości do `templates/AGENTS.md` („prowadź wynikiem, pomiń to, co nie zmienia decyzji człowieka"), odśwież kopię i dopisz test na obecność w obu plikach. Weryfikacja: testy zielone, budżet pliku nienaruszony.

## 7. Reguła podpowiadania opcji we wszystkich skillach

- [x] 7.1 Dopisz test iterujący po `skills/*/SKILL.md` i wymagający w każdym pliku reguły podawania wariantów natywnym mechanizmem wyboru harnessu, a następnie dodaj tę regułę do `ops-feature`, `ops-execute` i `ops-ship`. Weryfikacja: test wskazuje dokładnie cztery pozostałe pliki jako brakujące.
- [x] 7.2 Dodaj tę samą regułę do `skills/ops-review/SKILL.md`, `skills/ops-critique/SKILL.md`, `skills/ops-discover/SKILL.md` i `skills/init/SKILL.md`, nie zmieniając ich etapów. Weryfikacja: test z 7.1 zielony dla wszystkich skilli, `git diff` tych czterech plików pokazuje wyłącznie dodane linie.
- [x] 7.3 Dopisz do `ops-review` regułę, że pominięcia podetapów (`--no-spec`, `--no-security`, `--no-cross`) zapisuje ten, kto review uruchamia, w formacie `review/<podetap>`; dołóż test. Weryfikacja: testy zielone.

## 8. Starsze projekty i dokumentacja

- [x] 8.1 Dopisz do `ops-feature` i `ops-ship` wykrycie starszej instrukcji lub szablonu bez nowych elementów i zgłoszenie tego człowiekowi, bez nadpisywania; dołóż test. Weryfikacja: testy zielone, żaden skill nie nadpisuje plików użytkownika.
- [x] 8.2 Rozszerz `tests/e2e_smoke.sh` o asercje na pole `skipped` w `handoff.md`, linię `Pominięte bramki:` w szablonie PR i regułę zwięzłości w `AGENTS.md`, oraz o przebieg dla hosta gitlab sprawdzający szablon MR. Weryfikacja: `make e2e` PASS, cztery nowe asercje obecne.
- [x] 8.3 Zaktualizuj `README.md`: wiersz ściągawki, akapit o Codeksie z wywołaniem `ops-execute`, lista skilli w sekcji „Stos" (sześć staje się siedmioma) oraz zdanie o trzech etapach niepomijalnych. Weryfikacja: `grep -n "ops-execute" README.md` pokazuje oba miejsca, opis nie obiecuje wymuszonych subagentów.
- [x] 8.4 Zapisz ADR `docs/adr/0004-router-bramek-zamiast-wymuszonego-trybu.md`: rozdzielenie nakazu od rekomendacji, trzy etapy niepomijalne, model czterech stanów etapu, TDD jako reguła projektu wobec worktree jako rekomendacji. Weryfikacja: plik zgodny układem z `docs/adr/0003-*.md`.

## 9. Weryfikacja całości

- [x] 9.1 Uruchom `make check` i wklej ostatnie linie do `evidence.md` wraz z `sha` bieżącego `HEAD`. Weryfikacja: bramka zielona, wynik w pliku.
- [x] 9.2 Uruchom `make e2e` i zapisz wynik w `evidence.md`. Weryfikacja: PASS, asercje z 8.2 potwierdzone w świeżym repozytorium.
- [x] 9.3 Uruchom `/opsx:verify ops-feature-router` i potwierdź zgodność z trzema deltami specu. Weryfikacja: werdykt PASS z `sha` zapisany w `evidence.md`.

## Workflow follow-up

- Uruchom `ops-review ops-feature-router` przed scaleniem i napraw każdy BLOCKER oraz WARN.
- Uruchom `ops-ship ops-feature-router`; praca agenta kończy się na lokalnym commicie — push, PR i merge wykonuje człowiek.
- Po scaleniu zarchiwizuj zmianę i odśwież architekturę z zapisanego zakresu, o ile etap `archive-refresh` nie został pominięty.
