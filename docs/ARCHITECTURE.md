# Architektura ai-developer-ops

![Diagram sekwencji](architecture.svg)

## Legenda uczestników

- **developer** — wejście użytkownika
- **ops-architect (etap design-diagram)** — `skills/ops-architect`
- **hooks.json** — `hooks/hooks.json`
- **init.sh (rozpoznanie i raport)** — `scripts/init.sh`
- **install.sh** — `scripts/install.sh`
- **opcjonalna bramka pre-push** — `githooks/pre-push`
- **serwisy (5)** — `scripts/aidevops-root.sh`, `scripts/docs-fresh.sh`, `scripts/protect-paths.sh`, `scripts/render_arch.py`, `scripts/stop-gate.sh`
- **magazyn artefaktow (poza projektem)** — `.tmp`
- **skille i agenci** — `skills`

## Ostatnia aktualizacja

- Data: 2026-12-01
- Zakres: ops-architect: etap design-diagram, artefakty w magazynie poza projektem
- Commit: `efa2a47`
