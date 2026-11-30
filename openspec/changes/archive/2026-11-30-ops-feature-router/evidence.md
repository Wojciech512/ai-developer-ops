# Evidence: ops-feature-router
## make check
---------------------------------------------------------------------- Ran 322 tests in 15.801s  OK 
tree: 3edb7d0af9ba25c1b349e681ee1d051390fdfc9c
## e2e
PASS — E2E_SMOKE_OK; nowe asercje: skipped w handoff, sha w evidence, "Pominięte bramki:" w szablonie PR, "Prowadź wynikiem" i klauzula DoD w AGENTS.md, przebieg dla hosta gitlab ze szablonem MR
tree: 3edb7d0af9ba25c1b349e681ee1d051390fdfc9c
## review A (poprawność)
PASS po poprawce — 1 BLOCKER, 0 WARN. `/code-review high` na drzewie roboczym znalazł regresję wprowadzoną przez tę zmianę: przepisanie `templates/handoff.md` skasowało wartość `ready-to-push` z enuma `status`, którą `ops-ship` nadal ustawia. Przyczyna: plik przepisany na podstawie nieśledzonej kopii `.aidevops/templates/handoff.md`, zdryfowanej względem źródła prawdy. Naprawione — enum przywrócony w oryginalnej kolejności, diff sprowadzony do dodania `skipped: none`; test `test_handoff_status_lists_the_value_ops_ship_sets`.
tree: 3edb7d0af9ba25c1b349e681ee1d051390fdfc9c
## review B (drugi model)
Pierwszy przebieg: FAIL — 4 BLOCKER, 5 WARN (Codex `gpt-6-astra`). Wszystkie naprawione: (1) kontrola aktualności werdyktu porównywała `sha..HEAD` i nie widziała niezacommitowanego kodu, a `ops-ship` commituje dopiero w kroku 5 — teraz porównanie bez drugiej rewizji plus `git status --porcelain --untracked-files=all`; (2) „first two of those four" było sprzeczne — stany przepuszczające wymienione wprost; (3) brak reguły, że wykonanie pominiętego etapu zastępuje wpis `skipped` — dopisane w routerze i w ship; (4) klauzula DoD pozwalała przykryć znaleziony BLOCKER pominięciem — wykluczone wprost; (5) `ops-review` nie zapisywał `sha` ani werdyktu spec, choć ship czyta ich brak jako stan nieznany — dopisane; (6) testy asertowały słowa, `StageState` odrzucał poprawne `review/security`, a `-k stage_state` nie matchował nic — katalog przyjmuje podetapy, komenda poprawiona na `-k StageState`, dodane asercje na nowe reguły; (7) `ops-review` kazał zapisać pominięcie podetapu do nieistniejącego `handoff.md` — określone zachowanie bez katalogu zmiany; (8) tryb `worker` obiecany dla wejścia bez katalogu, choć agent wymaga `openspec/changes/<id>/` — ograniczenie nazwane; (9) wartość `ready-to-push` przywrócona.

Drugi przebieg: FAIL — 7 z 9 zamkniętych, 2 otwarte plus 1 nowe ustalenie. (a) Poprawka nr 1 była niepełna i tworzyła zakleszczenie: review zapisywał `sha: HEAD`, ale oceniał niezacommitowane drzewo, więc porównanie zawsze dawało „nieaktualny" i wydanie nigdy by nie przeszło. (b) Nowy BLOCKER: `ops-review` zapisywał lokalny `git rev-parse HEAD` także przy review PR/MR na kodzie zdalnym, więc werdykt celu A trafiał na lokalny commit B. (c) WARN: `StageState` wciąż testował wyłącznie parser pominięć, a komenda `-k stage_state` nie matchowała żadnego testu.

Naprawione: dowód identyfikuje sprawdzoną treść, nie HEAD — `content: <odcisk>` dla pracy lokalnej (odcisk z `git diff HEAD` plus posortowane nazwy i treści plików nieśledzonych, przez `shasum`), `rev: <sha>` dla PR/MR albo wierzchołka gałęzi; `ops-ship` porównuje tylko jednorodne wartości i ma zakaz podstawiania HEAD; nowa klasa `ReleaseDecision` koduje regułę wydania jako logikę wykonywalną (9 testów: wszystko zaliczone przechodzi, etap nieuruchomiony blokuje, pominięcie z powodem przechodzi, pominięcie bez powodu blokuje, pominięcie nie przykrywa nierozwiązanego ustalenia, bramka jakości niepomijalna, werdykt z innej treści jest nieaktualny, werdykt bez identyfikatora jest nieznany a nie nieaktualny, ponowne uruchomienie na bieżącej treści odblokowuje); komenda w planie poprawiona na `-k StageState` i `-k ReleaseDecision`. Trzeci przebieg: FAIL — odcisk z `git diff HEAD` identyfikował różnicę, nie treść (zacommitowanie niepowiązanego pliku nie zmieniało odcisku), a `rev` porównywane z headem tego samego PR-a przepuszczało lokalne commity ponad nim. Zastąpione znormalizowanym identyfikatorem drzewa git.

Czwarty przebieg: FAIL — `read-tree HEAD` zostawiał w indeksie już zacommitowane pliki procesu, więc commit `evidence.md` unieważniał werdykty, a `git add -A -- .` z podkatalogu gubił zmiany poza nim. Zastąpione jedną procedurą normalizacji zakotwiczoną w korzeniu, usuwającą katalog zmiany z tymczasowego indeksu.

Piąty przebieg: FAIL — `git rm --cached` bez `-f` odmawia przy starszej rewizji (zweryfikowane empirycznie), a bez przerwania chain `write-tree` zwracałby cicho błędny identyfikator; dwa WARN-y o testach porównujących surowe drzewo ze znormalizowanym i o dziedziczeniu `GIT_*` z `os.environ`. Dodane `set -e` i `-f`, testy normalizują obie strony i łączą je z decyzją wydania, fixture używa `env_without_git()`.

Szósty przebieg: **PASS** — bez nowych istotnych ustaleń.
tree: 3edb7d0af9ba25c1b349e681ee1d051390fdfc9c
## security
PASS — 0 ustaleń. Cała zmiana to markdown (skille, szablony, instrukcje, artefakty OpenSpec) plus dwa pliki wyłącznie testowe. Żaden plik produkcyjny nie został tknięty: `scripts/init.sh`, `deny-push.sh`, `protect-paths.sh`, `render_arch.py` bez zmian. Nowe linie w `tests/e2e_smoke.sh` zakładają dwa dodatkowe repozytoria jednorazowe w `mktemp` ze zdalnymi z przykładowych URL-i i robią `grep -q` na literałach — bez `eval`, bez komendy budowanej ze zmiennej, bez ścieżek z wejścia zewnętrznego. Powierzchnia bezpieczeństwa tej zmiany jest zerowa.
tree: 3edb7d0af9ba25c1b349e681ee1d051390fdfc9c
## spec
PASS po poprawce — 1 BLOCKER, 1 WARN. Weryfikacja wobec trzech delt: 25/26 zadań ukończonych (ostatnie to sama weryfikacja). Rozbieżność: wymaganie „Każdy przystanek podaje gotowe warianty odpowiedzi" żąda natywnego mechanizmu wyboru harnessu wraz z fallbackiem, a wpisana w siedem skilli reguła mówiła tylko „options to pick", nie nazywając mechanizmu. Naprawione we wszystkich siedmiu plikach; test wzmocniony o asercję `option picker`. WARN pozostaje świadomie: scenariusze opisujące zachowanie agenta w czasie działania (np. „Człowiek prosi o rekomendację") są weryfikowalne tylko przez obecność reguły w instrukcji, nie testem jednostkowym — instrukcja jest tu produktem, więc dowodem jest jej treść plus logika modelu stanów w klasie `StageState`.
tree: 3edb7d0af9ba25c1b349e681ee1d051390fdfc9c
## critique (ops-critique, gpt-6-astra)
FAIL — 4 BLOCKER, 10 WARN, 3 NOTE. Wszystkie naniesione na artefakty; cztery blokery rozstrzygnięte decyzją człowieka. Raport: critique.md
tree: 3edb7d0af9ba25c1b349e681ee1d051390fdfc9c
## task 1.1 — nazwa skilla apply w Codeksie
NIEPOTWIERDZONA. ~/.codex/skills zawiera wyłącznie skille systemowe (imagegen, openai-docs, review-agent, skill-creator, skill-installer); żadnego OpenSpec. Dotychczasowy $openspec-apply w ops-feature wskazywał na nieistniejący skill. ops-execute opisuje go rolą ("the OpenSpec apply skill available in that harness") i każe potwierdzić nazwę w harnessie.
tree: 3edb7d0af9ba25c1b349e681ee1d051390fdfc9c
