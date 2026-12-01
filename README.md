# ai-developer-ops

Jeden proces tworzenia oprogramowania z agentami AI. Działa z samym Claude Code, samym Codex albo oboma. Wariant jest wykrywany, nie wybierany.

To repo jest pluginem Claude Code (`.claude-plugin/`) i paczką skilli w standardzie SKILL.md, którą czyta Codex. Jedno repo, jedno źródło.

## Stos
- Spec: OpenSpec (`/opsx:explore`, `/opsx:propose`, `/opsx:apply`, `/opsx:verify`, `/opsx:archive`)
- Wykonanie: Superpowers (TDD, świeży subagent na zadanie, dwustopniowy review) w Claude; subagenci TOML w Codex
- Review: `/code-review` (Claude), `codex review` (Codex), `/codex:adversarial-review` (plugin OpenAI, gdy są oba)
- E2E: playwright-cli + Playwright Test
- Security: plugin security Anthropic, Codex Security plugin
- Nasze spoiwo: 8 skilli, 1 agent Claude, 5 agentów Codex, 4 hooki pluginu, wspólny resolver korzenia artefaktów

## Instalacja — raz na komputer i to wszystko
    git clone https://github.com/Wojciech512/ai-developer-ops ~/.ai-developer-ops
    ~/.ai-developer-ops/scripts/install.sh

**Projektu nie trzeba inicjalizować.** Hooki są zarejestrowane na poziomie pluginu, skille czytane z drzewa narzędzia, agenci Codexa instalowani raz na maszynę — więc proces działa w każdym repozytorium od razu i **nie wnosi do niego żadnego pliku**. Wariant harnessu i hosting są wykrywane w czasie działania, nie zapisywane w projekcie.

`/ai-developer-ops:init` (Codex: `$init`) jest dobrowolnym raportem, nie krokiem wstępnym: mówi, co wykrył, jaka jest bramka jakości tego projektu i czego narzędzie świadomie nie zapewnia.

## Gdzie leżą artefakty

**To repozytorium dogfooduje regułę w pełni**: jego własne specyfikacje, zmiany i ADR-y nie są śledzone w gicie. Leżą w jego magazynie, tak samo jak dla każdego innego projektu:

    openspec list --store ai-developer-ops-<skrót>        # zmiany i specyfikacje
    ls ~/.ai-developer-ops/.tmp/ai-developer-ops/data     # magazyn i warsztaty
    ls ~/.ai-developer-ops/.tmp/ai-developer-ops/data/adr # decyzje architektoniczne

Identyfikator magazynu podaje `ado_store_id` z `scripts/aidevops-root.sh`. Świeży klon z GitHuba nie niesie tych artefaktów — historia decyzji zostaje w obiektach gita (`git log -- openspec docs/adr`), ale drzewo robocze i CI ich nie widzą. To świadomy koszt reguły „nic nie wchodzi do projektu", przyjęty, żeby nie mieć dla samego narzędzia wyjątku, którego nie da się sprawdzić.

Wszystko, co powstaje w trakcie pracy — propozycja, projekt, plan, dowody, przekazanie, diagramy, dokumenty architektury, notatki — leży poza projektem, pod `~/.ai-developer-ops/.tmp/<nazwa-katalogu-projektu>/data/`: magazyn OpenSpec w `data/openspec/` (jeden na projekt, adresowany `--store`) i warsztat `data/<funkcjonalność>/` na plany, diagramy i notatki. `.tmp/` jest ignorowane, więc nic z tego nie da się zacommitować. W projekcie powstaje wyłącznie **zamówiona zmiana produktu** i jej commit.

## Bramka jakości
Bramką jest własna komenda projektu, ustalana przez `ops-discover` w kolejności: cel kontrolny istniejącego pliku budowania, menedżer zadań ekosystemu, konfiguracja testów. Nieustalona komenda **blokuje** zakończenie tury, bo niemożność oceny nie jest zgodą — ale tylko w projekcie, dla którego istnieje powiązany korzeń artefaktów, żeby globalny hook nie blokował cudzej pracy.

Kontrola przed `git push` jest opcją, nie obietnicą: jej włączenie zmienia konfigurację Twojego repozytorium, więc robisz to sam:

    git config core.hooksPath ~/.ai-developer-ops/githooks

## Proces
spec (OpenSpec) -> plan i tasks -> wykonanie w trybie, który wybierasz przez `ops-execute` -> bramka projektu w hooku -> review (spec, poprawność, security, drugi model) -> PR/MR. Człowiek decyduje trzy razy: propose, plan, merge. Pominąć wolno każdy etap poza `proposal`, `ship` i zieloną bramką; powód ląduje w `handoff.md` i w treści PR/MR.

## Ściągawka według sytuacji

| Sytuacja | Wypisujesz | Co się dzieje pod spodem |
|---|---|---|
| Zmiana większa niż jedno zdanie | `/ai-developer-ops:ops-feature <id> "<cel>"` | router bramek: na każdym etapie rekomendacja i warianty do wyboru. OpenSpec propose -> `ops-critique` -> `ops-architect` (opcjonalny diagram przed planem) -> `ops-execute` (tryb wybierasz Ty) -> `ops-review` -> `ops-ship`. Pominąć wolno każdy etap poza `proposal`, `ship` i zieloną bramką; powód ląduje w `handoff.md` i w treści PR/MR |
| Bug | `/superpowers:systematic-debugging`, potem `/ai-developer-ops:ops-review <zakres fiksa>` | test odtwarzający -> przyczyna -> fix; cztery etapy review. `HEAD~1..HEAD` dopiero gdy cały fix siedzi w ostatnim commicie |
| Review czegokolwiek (PR, MR, gałąź, ścieżka) | `/ai-developer-ops:ops-review <target>` | `/code-review`, security, drugi model |
| Poprawka na jedno zdanie | zwykła prośba | hooki i `make check` pilnują; TDD z `AGENTS.md` odpala się samo |
| PR/MR | `/ai-developer-ops:ops-ship <id>` | warunki wstępne, szablon, dowody, boty |
| Pytanie o API biblioteki | `@agent-docs-researcher <pytanie>` | Context7 w subagencie |

**Czego nie mieszać.** Jeden plan i tylko jeden: `openspec/changes/<id>/tasks.md` — `superpowers:brainstorming` i `superpowers:writing-plans` odpalaj wyłącznie ręcznie, żeby nie powstał drugi plan, a zmianę prowadzoną przez OpenSpec zamykaj przez `ops-ship`, nie przez `superpowers:finishing-a-development-branch`. Bug zostaje bugiem nawet gdy fix ma jedną linię: test odtwarzający jest obowiązkowy.

**W Codex nie ma Superpowers.** Proces niosą skille `ops-*` z agentami TOML (`worker`, `reviewer`, `tester`, `explorer`, `docs_researcher`), wywołania to `$ops-feature`, `$ops-architect`, `$ops-execute`, `$ops-review`, `$ops-ship`. Zamiast `systematic-debugging` regułę buga niesie `AGENTS.md` (najpierw test odtwarzający) plus agent `tester`, a agent od dokumentacji nazywa się `docs_researcher` z podkreśleniem.

## Pliki
- `PROTOCOL.md` komunikacja Claude Code <-> Codex
- `MODELS.md` model per etap
- `LINKS.md` źródła
- `skills/` init, review, feature, plan-critique, ship
- `scripts/` install.sh (maszyna), init.sh (projekt), hooki bramek
- `templates/` AGENTS.md, Makefile, CI, PR/MR template
