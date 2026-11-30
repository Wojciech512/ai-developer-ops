# Proposal

## Why

`ops-feature` nie wszedł do codziennego użytku, bo dyktuje nie tylko *co* ma powstać, ale też *jak* ma przebiegać implementacja: krok 4 nakazuje worktree, `subagent-driven-development` i TDD, bez alternatywy. Przy zadaniach splecionych ze sobą albo przy pracy, którą użytkownik chce prowadzić sam, ten nakaz jest przeszkodą — więc skill jest omijany, a razem z nim omijane są warstwy, które realnie łapią defekty (krytyka drugim modelem, czterostopniowy review, dowody). Celem zmiany jest zachowanie tych warstw przy jednoczesnym oddaniu człowiekowi decyzji o trybie pracy.

## What Changes

- `ops-feature` przestaje być rurą i staje się routerem bramek: na wejściu w każdy etap podaje jedną rekomendację z uzasadnieniem, wypisuje alternatywy i czeka na wybór człowieka. Dotychczasowe trzy bramki (proposal, plan, merge) zostają; dochodzi przystanek na pozostałych etapach.
- **BREAKING** Etap wolno pominąć, z trzema wyjątkami niepomijalnymi: proposal (tworzy katalog zmiany, `handoff.md` i `tasks.md`, bez których nie ma gdzie zapisać pominięcia), ship (produkuje `scope.txt` i raport odstępstw) oraz zielona bramka `make check` (pilnuje jej mechanicznie `scripts/stop-gate.sh`). Pominięcie nie jest ciche: powód ląduje w `handoff.md` w nowym polu `skipped`, a `ops-ship` zbiera listę do `pr-body.md`.
- Nowy skill `ops-execute` przejmuje wybór trybu implementacji i oferuje cztery: `superpowers:subagent-driven-development`, `superpowers:executing-plans` (inline), tryb ręczny (agent wykonuje wyłącznie bieżące polecenie człowieka) oraz tryb oparty na agencie `worker` dla Codexa. Skill jest wywoływalny także poza `ops-feature`, na przykład przy fiksach bugów, i wtedy przyjmuje zadanie z polecenia człowieka zamiast z `tasks.md`.
- Izolacja w worktree schodzi wewnątrz `ops-feature`/`ops-execute` do rangi rekomendacji z nazwanym kosztem i zyskiem. Reguła TDD pozostaje wiążąca w każdym trybie wykonania — niesie ją instrukcja projektu, nie wybrany tryb.
- **BREAKING** `ops-ship` zmienia warunki wstępne: każdy wymagany etap MUST mieć aktualny wynik pozytywny albo jawne pominięcie z powodem. Stan nieznany, przerwany i brak dowodu zatrzymują wydanie tak samo jak nierozwiązany BLOCKER — brak etapu przestaje być traktowany jak etap zaliczony.
- **BREAKING** `AGENTS.md` i `templates/AGENTS.md` tracą nakaz „jedno zadanie = jeden świeży kontekst", bo to on wymuszał subagentów; reguła TDD zostaje. Definition of Done dostaje klauzulę wyjątku: punkt spełnia także etap pominięty z zapisanym powodem. Dochodzi reguła zwięzłości wypowiedzi agenta.
- Agent przestaje odpowiadać ścianą tekstu: reguła „prowadź wynikiem, pomiń to, co nie zmienia decyzji" wchodzi do instrukcji projektu, a każdy skill `ops-*` dostaje jej konkretną formę — przystanek na decyzji człowieka podaje gotowe warianty natywnym mechanizmem wyboru harnessu, zamiast opisywać możliwości prozą.
- Decyzja o pominięciu odświeżenia architektury zapada przed przygotowaniem wydania, żeby lista odstępstw w `pr-body.md` była kompletna w momencie, w którym człowiek ją czyta.
- Projekty założone wcześniej zachowują własne `AGENTS.md` i szablony PR/MR, bo `init.sh` ich nie nadpisuje. Skille muszą więc wykryć starą wersję instrukcji albo szablonu i zgłosić to człowiekowi, a raport odstępstw dopisać nawet bez przygotowanego miejsca w szablonie.
- `ops-review` bez zmian w logice: etap poprawności pozostaje obowiązkowy, gdy review jest uruchamiany. Pomijalny jest cały review jako etap `ops-feature`, nie jego rdzeń. Pominięcia podetapów (`--no-spec`, `--no-security`, `--no-cross`) zapisuje ten, kto review uruchamia.

Poza zakresem: zmiana etapów i logiki `ops-review`, `ops-critique` oraz `ops-discover` ponad dopisanie im reguły zwięzłości i podpowiadania opcji; nowe tryby wykonania ponad wymienione cztery; jakakolwiek zmiana zakazu pushowania przez agenta; zmiana zachowania `scripts/stop-gate.sh`.

## Capabilities

### New Capabilities

- `workflow-routing`: prowadzenie zmiany przez etapy procesu — rekomendacja trybu na każdym etapie, wybór należący do człowieka, świadome pominięcie etapu z zapisanym powodem, stan wyniku każdego etapu i raport odstępstw przed mergem.

### Modified Capabilities

- `architecture-discovery`: wymaganie „Rekonesans jest wywoływany przez init i po scaleniu zmiany" stanowi, że `ops-feature` SHALL po archiwizacji wywołać `ops-discover --refresh`. Skoro etap jest pomijalny, bezwarunkowe SHALL przestaje być prawdziwe — wymaganie musi rozróżnić przebieg normalny od pominięcia zdecydowanego przed wydaniem.
- `agent-guardrails`: wymaganie „Skill wydania przygotowuje wydanie, ale go nie wykonuje" ma scenariusz, w którym niespełnione warunki wstępne zatrzymują wydanie. Trzeba w nim rozdzielić trzy stany etapu — zaliczony, niezaliczony, nieznany — i uznać świadome pominięcie z powodem za czwarty, przepuszczający, ale raportowany.

## Impact

Skille: `skills/ops-feature/SKILL.md` (przepisany jako router), `skills/ops-execute/SKILL.md` (nowy), `skills/ops-ship/SKILL.md` (warunki wstępne i raport odstępstw). Regułę zwięzłości i podpowiadania opcji dostają dodatkowo `skills/ops-review/SKILL.md`, `skills/ops-critique/SKILL.md`, `skills/ops-discover/SKILL.md` i `skills/init/SKILL.md` — po jednej linii, bez zmiany ich etapów.

Instrukcje i szablony: `templates/AGENTS.md` i kopia `AGENTS.md` (linia procesu, Definition of Done, reguła zwięzłości), `templates/handoff.md` i `.aidevops/templates/handoff.md` (pole `skipped`), `templates/pull_request_template.md`, `templates/merge_request_template.md` oraz zainstalowana kopia `.github/pull_request_template.md` (miejsce na pominięte bramki), `README.md` (wiersz ściągawki, akapit o Codeksie, lista skilli).

Testy: `tests/test_render_arch.py` klasa `Integrations` czyta pliki skilli jako tekst i wymaga dla `ops-feature` ciągów `ops-discover --refresh --scope`, `scope.txt`, `YYYY-MM-DD`, `docs(architecture): refresh after`, `working tree is clean`, zabraniając `merge-base`. Przepisany skill musi je zachować. `tests/e2e_smoke.sh` sprawdza dziś instalację, idempotencję i treść `AGENTS.md`; dochodzą asercje na pole `skipped`, linię odstępstw w szablonie PR oraz regułę zwięzłości, a także przebieg dla hosta gitlab, bo zmieniany jest również szablon MR.

Harnessy: jedno źródło `SKILL.md` obsługuje Claude Code i Codexa, więc `ops-execute` musi nazywać ścieżkę Codexa obok ścieżki Claude. Dokładna nazwa skilla apply w Codeksie nie jest zdefiniowana w tym repo (`codex/config.snippet.toml` nie zawiera mapowania nazw) — plan zakłada jej weryfikację przed wpisaniem do pliku. Rejestracja nowego skilla nie jest potrzebna: `.claude-plugin/plugin.json` nie wymienia skilli, katalog `skills/` jest skanowany.
