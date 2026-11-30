# ADR 0003: Bramka jakości odmawia w swoim zakresie, milczy poza nim

- Status: zaakceptowana
- Data: 2026-10-28
- Zmiana: `init-no-footprint` (`openspec/changes/init-no-footprint/`)

## Kontekst

`scripts/stop-gate.sh` miał linię:

```sh
if ! { [ -f Makefile ] && grep -q '^check:' Makefile; }; then exit 0; fi
```

`templates/pre-push` miał jej odpowiednik. Obie konstrukcje kończą się **powodzeniem**, gdy bramki nie znajdą. Projekt z własnym systemem budowania nie dostawał bramki wcale — `cp_if_absent` nie ruszał istniejącego `Makefile` — i nikt nie był o tym informowany. To fail-open: bramka, która nie umie ocenić sytuacji, przepuszcza.

Przeniesienie bramki do `.aidevops/Makefile` likwiduje kolizję z `Makefile` projektu, ale samo w sobie nie naprawia fail-open.

## Decyzja

Naiwne „zawsze blokuj, gdy nie znajdziesz celu `check`" byłoby **gorsze** od obecnego błędu. `stop-gate.sh` jest zarejestrowany jako hook `Stop` na poziomie wtyczki (`hooks/hooks.json`), więc uruchamia się w każdym projekcie na maszynie — także takim, który nigdy nie widział `init`. Bezwarunkowa odmowa blokowałaby każdą turę w każdym cudzym repozytorium.

Rozróżniamy więc **zakres** od **sprawności**:

- Projekt **poza zakresem** narzędzia (brak katalogu `.aidevops/`) → cisza. Nie ma tam czego tracić, bo bramki nigdy nie obiecano. To nie jest fail-open.
- Projekt **w zakresie** → bramka musi dać się uruchomić. Brak pliku bramki, brak celu `check`, niedostępne `make`, nieudane ustalenie stanu drzewa — każde z osobna jest niemożnością oceny i kończy się odmową z komunikatem nazywającym brakujący element.

Kolejność kontroli jest częścią decyzji, nie szczegółem implementacji. Sprawdzenie instalacji wyprzedza skrót „drzewo robocze czyste, nie ma czego sprawdzać". Odwrotna kolejność przepuszczałaby usunięcie ignorowanego pliku bramki — operację, która nie brudzi drzewa roboczego, więc przeszłaby niezauważona.

`pre-push` nie potrzebuje pojęcia zakresu: instaluje go wyłącznie `init`, więc jego istnienie **jest** zakresem. Jest bezwarunkowo fail-closed.

Rozstrzygnikiem układu jest obecność `.aidevops/Makefile`, nie samego `.aidevops/`. To repozytorium ma `.aidevops/` od dawna i musi zostać na `Makefile` w korzeniu i `docs/`; rozstrzyganie po katalogu zepsułoby jego własną bramkę. Resolver jest jeden, wspólny dla rekonesansu, bramki kończącej turę, hooka przed wypchnięciem i formatowania — dwa niezależne domysły to gwarancja rozjazdu, w którym rekonesans pisze jedne pliki, a bramka sprawdza drugie.

## Konsekwencje

- Projekt z `.aidevops/`, ale z uszkodzoną bramką, zostanie zablokowany. To jest zamierzone; komunikat nazywa brakujący element, żeby odblokowanie było oczywiste.
- Granica gwarancji ochrony plików bramki jest węższa niż „agent nie może ich edytować": `protect-paths.sh` to hook narzędzi edycji w harnessie obsługującym hooki. Zapis przez powłokę i wariant bez hooków pozostają poza mechanizmem, a specyfikacja mówi to wprost zamiast obiecywać więcej, niż egzekwuje.
- `init` musi wypełnić cele w pliku bramki, który sam objął ochroną. To autoryzowany przebieg konfiguracji, wymieniany w raporcie jako świadome, jednorazowe podniesienie uprawnień.
