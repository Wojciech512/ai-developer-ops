# ADR 0002: narzędzie nie wchodzi do projektu, bo nie musi

- Status: zaakceptowana
- Data: 2026-10-28, przepisana 2026-11-30
- Zmiana: `init-no-footprint` (magazyn tej zmiany)

## Kontekst

`init` dopisywał linię do śledzonego `.gitignore`, kopiował dziewięć plików w cztery miejsca drzewa i kończył się instrukcją `Commit "chore: ai-developer-ops init"`. Po uruchomieniu w cudzym projekcie `git status` był brudny, a historia dostawała commit, o który nikt nie prosił. Narzędzie procesu zachowywało się jak współautor repozytorium.

Pierwotna wersja tego ADR-u przyjmowała, że `init` ma zostać instalatorem, tylko dyskretnym: artefakty miały przenieść się do `.aidevops/`, a mechanizmem ukrywania miał być plik wykluczeń repozytorium zamiast `.gitignore`. To była redukcja śladu, nie jego usunięcie — pliki nadal lądowały w cudzym projekcie, nadal trzeba je było odświeżać, a projekt nadal wymagał kroku inicjalizacji.

Rozpoznanie pokazało, że kroku można nie mieć wcale. Trzy z czterech warstw procesu były już globalne: wszystkie hooki są zarejestrowane w `hooks/hooks.json` na poziomie pluginu przez `${CLAUDE_PLUGIN_ROOT}`, skille czytane są z drzewa narzędzia, a `~/.codex/agents/` niesie agentów Codexa od `install.sh`. W projekcie żyły dokładnie dwie wartości stanu — wariant i hosting — oba wyznaczalne w czasie działania.

## Decyzja

**Narzędzie nie wnosi do projektu żadnego pliku.** Nie `.aidevops/`, nie `AGENTS.md`, nie `openspec/`, nie hooka gita, nie wpisu w konfiguracji repozytorium. `init` przestaje być instalatorem i zostaje rozpoznaniem oraz raportem.

Pięć rozstrzygnięć, każde oparte o sprawdzony fakt:

1. **Artefakty mają jeden korzeń w drzewie narzędzia**: `<narzędzie>/.tmp/<nazwa-katalogu-projektu>/data/`, z magazynem OpenSpec w `data/openspec/` i warsztatem `data/<funkcjonalność>/`. Korzeniem rejestracji magazynu jest `data/`, nie `data/openspec/` — sprawdzone przez założenie testowego magazynu: `store setup` tworzy w podanym korzeniu `openspec/{specs,changes}` oraz `.openspec-store/`, więc wskazanie `data/openspec/` dałoby podwójne zagnieżdżenie. Tworzy `setup`, nie `register`, bo ten drugi adoptuje magazyn istniejący; `--no-init-git` jest konieczne, bo `setup` domyślnie zakłada repozytorium z commitem.

2. **Zamówiona zmiana produktu jest wyjątkiem, który potwierdza regułę.** Kod, testy i dokumentacja projektu powstają w projekcie i są tam commitowane, bo po to się narzędzia używa. Pierwsza wersja specu zabraniała jednego i drugiego, czyniąc proces sprzecznym sam ze sobą; wyłapała to krytyka.

3. **Korzeń niesie jawne powiązanie z repozytorium**, dla którego powstał. Nazwa katalogu nie jest unikalna, a bez tego sprawdzenia drugi projekt o tej samej nazwie uruchomiłby komendę pierwszego. Niezgodne powiązanie znaczy to samo co brak korzenia: proces nie jest tu używany, przepuść. To jest też jedyny predykat, po którym globalny hook rozstrzyga swój zakres.

4. **Wariant i hosting są wykrywane, nie zapisywane.** Katalog narzędzia rozstrzyga własna ścieżka resolvera — plik leży w drzewie narzędzia, kimkolwiek jest pytający, więc odpowiedź jest ta sama dla obu harnessów bez żadnej zmiennej środowiskowej. Wariant idzie ze zmiennych harnessu, hosting z adresu zdalnego. Wartość nieustalona zostaje nieustalona i nie jest zastępowana domyślną: kilka zdalnych wskazujących różne hostingi dają `unresolved`, bo zły domysł po cichu przygotowuje nie ten szablon.

5. **CI, szablony PR/MR i kontrola przed wypchnięciem wypadają z narzędzia.** GitHub i GitLab czytają pierwsze dwa wyłącznie z treści repozytorium, więc ukrywanie ich byłoby udawaniem bramki. Gitowy `pre-push` wymaga pliku hooka albo wpisu `core.hooksPath` — oba są śladem — więc zostaje opcją, której komendę raport podaje człowiekowi. Bramka agenta zostaje mechaniczna przez hook kończący turę, ale ten nie chroni wypchnięcia wykonywanego przez człowieka i dokumentacja tego nie udaje.

## Konsekwencje

Bramką jakości jest własna komenda projektu, ustalana przez rekonesans, a nie plik wnoszony przez narzędzie. Nieustalona komenda blokuje zakończenie tury, bo niemożność oceny nie jest zgodą — zasada z [ADR 0003](0003-bramka-fail-closed-w-zakresie.md), tutaj zastosowana do bramki zamiast do operacji zdalnych.

Ceną jest stan lokalny: rejestracja magazynu i korzeń artefaktów żyją na maszynie, więc klon narzędzia na drugim komputerze nie zobaczy planów z pierwszego. Narzędzie tego nie rozwiązuje; mówi, gdzie korzeń leży, żeby człowiek mógł go wersjonować osobno, jeśli chce.

Projekty zainicjalizowane starą wersją zostają ze swoimi plikami. Raport nazywa je jako zbędne i nigdy nie usuwa — pliki już śledzone są treścią cudzego repozytorium, a nie śladem, który narzędzie ma prawo sprzątać.

Mechanizm wykluczeń repozytorium, `.aidevops/Makefile`, wspólny resolver układu dokumentów i symlinkowanie stanu do dodatkowego drzewa roboczego przestały mieć przedmiot: wszystkie były środkami do ukrycia plików, które teraz w projekcie nie powstają. Ustalenia empiryczne o nich zostają w dowodach tej zmiany jako zapis, dlaczego ta droga była gorsza.
