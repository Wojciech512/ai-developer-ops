# ADR 0004: Router bramek zamiast wymuszonego trybu wykonania

- Status: zaakceptowana
- Data: 2026-11-29
- Zmiana: `ops-feature-router` (`openspec/changes/ops-feature-router/`)

## Kontekst

`ops-feature` istniał od października i został użyty raz, przy zmianie `docs-cheatsheet`. Potem nie był używany. Przyczyną nie był brak wartości etapów — przy tym jednym przebiegu etapy cross-model i correctness wyłapały trzy realne defekty — lecz krok 4, który nakazywał worktree, `subagent-driven-development` i TDD bez alternatywy. Nakaz „jedno zadanie = jeden świeży kontekst" z `AGENTS.md` wymuszał subagentów również poza skillem. Przy zadaniach splecionych ze sobą albo przy pracy prowadzonej ręcznie koszt tego trybu przewyższał zysk, więc omijany był cały skill, a razem z nim krytyka drugim modelem, czterostopniowy review i dowody.

Alternatywą rozważaną i odrzuconą było usunięcie skilla oraz wywoływanie `opsx`, `ops-critique`, `ops-review` i `ops-ship` osobno. Odrzucona, bo dwa kawałki procesu żyły wyłącznie w `ops-feature`: kopiowanie szablonów `handoff.md` i `evidence.md` przy starcie oraz cała ceremonia po merge (archiwizacja, `ops-discover --refresh` z zapisanego zakresu, commit `docs(architecture)`). Usunięcie skilla wycięłoby je po cichu.

## Decyzja

`ops-feature` zostaje, ale przestaje dyktować tryb. Na wejściu w każdy etap podaje jedną rekomendację z przesłanką wziętą ze stanu zmiany, wypisuje alternatywy jako warianty do wyboru i czeka. Wybór trybu implementacji wychodzi do osobnego skilla `ops-execute`, bo ta sama decyzja stoi też poza procesem zmiany — po diagnozie buga — a cztery tryby z kosztem każdego nie zmieściłyby się w etapie bez rozdęcia pliku.

Rozdzielamy **nakaz** od **rekomendacji** według tego, czy rzecz chroni wynik, czy tylko wygodę:

- Rekomendacją staje się izolacja w worktree. Przy jednej zmianie naraz jest narzutem, a jej brak nie psuje niczego poza komfortem.
- Nakazem zostaje TDD. Test przed implementacją chroni wynik, nie wygodę, i niesie go `AGENTS.md` niezależnie od wybranego trybu. Gdyby `ops-execute` nazywał TDD wyborem, a instrukcja nakazem, skill kłamałby użytkownikowi.
- Nakaz „jedno zadanie = jeden świeży kontekst" wypada z `AGENTS.md`, bo to on wymuszał subagentów i był właściwą przyczyną nieużywania skilla.

Pomijalność jest realna, ale ma trzy wyjątki wynikające z zależności, nie z ostrożności. `proposal` tworzy katalog zmiany oraz `handoff.md` i `tasks.md` — czyli miejsce, w którym zapisuje się pominięcie, więc „pominięcie proposal" jest sprzeczne samo w sobie. `ship` produkuje `scope.txt` i raport odstępstw, od których zależą etapy po nim. Zielona bramka `make check` jest wymuszana przez `scripts/stop-gate.sh`, więc obietnica jej pomijalności byłaby pusta.

Stan etapu zastępuje obecność sekcji w `evidence.md`. Etap jest zaliczony z aktualnym dowodem, niezaliczony, pominięty z powodem albo nieznany. Wydanie przechodzi tylko przy dwóch pierwszych wariantach rozstrzygnięcia — zaliczonym i pominiętym — a stan nieznany zatrzymuje je tak samo jak BLOCKER. Bez tego rozróżnienia przebieg, w którym review nigdy nie wystartował, spełniałby warunek „brak BLOCKER-a" i przechodziłby jak zaliczony; to był pierwszy bloker krytyki. Aktualność werdyktu rozstrzyga `sha` zapisane przy nim w `evidence.md`, porównywane z HEAD z wyłączeniem katalogu zmiany, żeby churn plików procesu nie unieważniał werdyktów.

Agent nie proponuje pominięcia — nigdy, także przy zmianie jednolinijkowej. Pomija człowiek, agent zapisuje. Wpis `skipped` nie wymazuje nierozwiązanego ustalenia: etap z BLOCKER-em pozostaje niezaliczony, bo inaczej pominięcie byłoby mechanizmem ukrywania defektów.

## Konsekwencje

Definition of Done w `AGENTS.md` staje się warunkowy: punkty o review, dowodach i zgodności specu spełnia także etap pominięty z zapisanym powodem. Przyjęte świadomie — instrukcja sprzeczna z zachowaniem skilli jest gorsza niż instrukcja warunkowa.

Odstępstwa są tanie w wykonaniu i drogie w ukryciu: każde wymaga powodu, trafia do `handoff.md`, a `ops-ship` przenosi listę do `pr-body.md`, czyli pod oczy człowieka dokładnie w chwili mergowania.

Decyzja o etapie `archive-refresh` zapada przed wydaniem, choć sam etap wykonuje się po scaleniu. Bez tego lista pominięć byłaby niekompletna w momencie, w którym jest czytana.

Reguła zwięzłości i podawania wariantów do wyboru mieszka w dwóch warstwach: ogólna w `templates/AGENTS.md`, konkretna forma w każdym skillu `ops-*`. Powtórzenie w siedmiu plikach pilnuje jeden test iterujący po `skills/*/SKILL.md`, który zapala się również, gdy ktoś doda ósmy skill bez tej reguły.
