# Evidence: init-no-footprint

## make check
Ran 408 tests — OK
tree: 6904a71b8d0e192349d86a14ffe88f47e3d392e1

## e2e
PASS — E2E_SMOKE_OK. Smoke dowodzi celu zmiany na prawdziwych skryptach: stan repozytorium przed i po `init.sh` jest identyczny (pliki śledzone, nieśledzone, ignorowane, `.git/config`, `.git/info/exclude`, `git log`), żaden z plików instalowanych przez starą wersję nie powstaje, korzeń artefaktów leży pod `.tmp/` narzędzia i niesie powiązanie oraz zapis bramki, zamówiona zmiana produktu rusza wyłącznie własne pliki, pozostałości starej wersji są nazwane i nietknięte, a host gitlab raportuje się osobno.
tree: 6904a71b8d0e192349d86a14ffe88f47e3d392e1

## zadanie 1.1 — warunek wejścia
SPEŁNIONY. `openspec/changes/archive/2026-11-30-ops-feature-router/` istnieje, `openspec/specs/workflow-routing/spec.md` ma dziesięć wymagań z katalogiem identyfikatorów etapów, a commit scalenia `3f5e088` jest w historii `main` (PR #3, squash). Archiwizacja zacommitowana jako `06df0b9`, scalona przez PR #4.
tree: 6904a71b8d0e192349d86a14ffe88f47e3d392e1

## ustalenia, które zmieniły plan w trakcie implementacji
- `scripts/render_arch.py` **nie** miał zahardkodowanych ścieżek: przyjmuje `--out`, `--root`, `--puml-out`, `--md-out`, więc grupa 6 zredukowała się do wskazania ścieżek przez `ops-discover` i do przeniesienia bramki dokumentów. Krytyka założyła inaczej.
- `~/.codex/agents/*.toml` okazały się symlinkami do tego repozytorium, więc zmiana agentów `worker`, `tester` i `reviewer` była aktywna natychmiast, bez ponownego `install.sh`.
- Katalog narzędzia rozstrzyga **własna ścieżka resolvera** (`BASH_SOURCE`), nie zmienna środowiskowa. To daje jedną odpowiedź dla obu harnessów bez żadnej konfiguracji i zamyka pytanie Q2 z krytyki prościej, niż przewidywał plan.
- `shellcheck` zyskał `-x`, bo skrypty zaczęły siebie nawzajem źródłować; bez tego `SC1091` wywracał lint.
- `templates/Makefile` zostaje jako materiał do skopiowania, ale jego przepis `docs-fresh` **musi** pozostać samodzielny, bo projekt, który go skopiuje, nie ma drzewa narzędzia. Test porównujący go z kopią w korzeniu zastąpiony testem samodzielności.
- Testy `test_init.py` i `StopGate` kopiują resolver do tymczasowego „katalogu narzędzia", bo inaczej zapisywałyby do prawdziwego `.tmp/`. To zarazem sprawdza samo rozstrzyganie ścieżki.

## review A (poprawność)
PASS/FAIL, liczba BLOCKER/WARN
tree: <do uzupełnienia>

## review B (drugi model)
PASS/FAIL, liczba BLOCKER/WARN
tree: <do uzupełnienia>

## security
PASS/FAIL
tree: <do uzupełnienia>

## spec
PASS/FAIL
tree: <do uzupełnienia>

## critique (ops-critique, gpt-6-astra)
Dwa przebiegi. Pierwszy: FAIL — 10 BLOCKER, 4 WARN, 4 pytania otwarte. Drugi: FAIL — 7 z 10 zamkniętych, 3 otwarte plus 1 nowy bloker o bazowym scenariuszu guardrails. Wszystkie naprawione przed implementacją; szczegóły w `critique.md`.
tree: 6904a71b8d0e192349d86a14ffe88f47e3d392e1
