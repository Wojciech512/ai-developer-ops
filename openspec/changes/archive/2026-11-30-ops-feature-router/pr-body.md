## Spec
openspec/changes/ops-feature-router/ (proposal · specs · design · tasks)

Nowa capability `workflow-routing`; delty do `architecture-discovery` i `agent-guardrails`.

## Co zmieniono
- `ops-feature` z zamkniętej rury na router bramek: jedna rekomendacja z przesłanką plus alternatywy jako warianty do wyboru, decyzja po stronie człowieka, stały katalog identyfikatorów etapów.
- Nowy skill `ops-execute` — jedyne miejsce pytające o tryb implementacji; cztery tryby (subagent na zadanie, inline, ręcznie, worker Codexa) z macierzą wejść dla pracy z katalogiem zmiany i bez niego.
- Pomijalność etapów z powodem w polu `skipped` w `handoff.md`; niepomijalne pozostają `proposal`, `ship` i zielona bramka `make check`. Pominięcie nie przykrywa nierozwiązanego ustalenia, a wykonanie etapu zastępuje jego pominięcie.
- `ops-ship` ocenia stan etapu (zaliczony z aktualnym dowodem / niezaliczony / pominięty z powodem / nieznany) zamiast obecności sekcji w `evidence.md`; aktualność werdyktu rozstrzyga znormalizowany identyfikator drzewa git.
- `AGENTS.md` bez nakazu jednego świeżego kontekstu na zadanie, z klauzulą wyjątku w Definition of Done i regułą zwięzłości; reguła podawania wariantów do wyboru w siedmiu skillach `ops-*`.
- Szablony: pole `skipped` w `handoff.md`, identyfikator treści w `evidence.md`, linia `Pominięte bramki:` w szablonach PR i MR.

## Dowody
`make check`: Ran 354 tests — OK
e2e: PASS · review A: PASS · review B: PASS · security: PASS
Pominięte bramki: none
(pełne: openspec/changes/ops-feature-router/evidence.md)

Krytyka przed kodem: FAIL (4 BLOCKER, 10 WARN) — wszystko naniesione, cztery blokery rozstrzygnięte decyzją człowieka. Review drugim modelem: szesć przebiegów, FAIL → PASS; raporty w `critique.md` i `evidence.md`.

## Ryzyka i rollback
- Pominięcia mogą stać się domyślną ścieżką. Mitygacja: agent nigdy ich nie proponuje, każde wymaga powodu, lista trafia do treści PR/MR przed mergem.
- Procedura normalizacji treści to sześciolinijkowy blok shella w instrukcji — wrażliwy na wykonanie krok po kroku. Mitygacja: `set -e` i `-f` opisane jako nośne, algorytm wykonywany w testach (`ContentIdentity`), nie tylko opisany.
- Nazwa skilla apply w Codeksie pozostaje niepotwierdzona: w tym Codeksie nie ma zainstalowanego żadnego skilla OpenSpec. `ops-execute` opisuje go rolą, nie nazwą własną.
- Rollback: revert commita. Brak stanu trwałego poza plikami tekstowymi.
