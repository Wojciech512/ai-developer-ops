# Architektura ai-developer-ops

![Diagram sekwencji](architecture.svg)

## Legenda uczestników

- **developer** — wejście użytkownika
- **hooks.json** — `hooks/hooks.json`
- **init.sh (rozpoznanie i raport)** — `scripts/init.sh`
- **install.sh** — `scripts/install.sh`
- **opcjonalna bramka pre-push** — `githooks/pre-push`
- **protect-paths.sh** — `scripts/protect-paths.sh`
- **render_arch.py** — `scripts/render_arch.py`
- **resolver korzenia artefaktow** — `scripts/aidevops-root.sh`
- **stop-gate.sh** — `scripts/stop-gate.sh`
- **magazyn artefaktow (poza projektem)** — `.tmp`
- **skille i agenci** — `skills`

## Ostatnia aktualizacja

- Data: 2026-11-30
- Zakres: init-no-footprint: proces bez inicjalizacji, artefakty poza projektem
- Commit: `6a5e816`
