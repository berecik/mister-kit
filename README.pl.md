# mister-kit: warsztat do rdzeni MiSTer FPGA

[English](README.md)

Wszystko, co rdzenie Elwro 800, Z88, CA80 i MERA-400 budowały każdy dla siebie, w jednym miejscu: szkielet
rdzenia działający od pierwszej minuty, biblioteka symulatora oraz narzędzia do kompilacji, wgrywania i testów
na MiSTerze.

    bin/mister-doctor                  # czy ten komputer jest gotowy?
    bin/mister-new Odra --with t80     # nowy rdzeń w ~/dev/odra-mister
    cd ~/dev/odra-mister
    make test                          # testy w symulatorze (w szkielecie przechodzi 8)
    make run                           # rdzeń w oknie, klawisze z tej klawiatury
    make build                         # Quartus w dockerze -> build/Odra_RRRRMMDD.rbf + raport czasowy
    make deploy                        # kopiuje na MiSTera i uruchamia
    make live                          # test na MiSTerze ze zrzutami ekranu; na koniec powrót do menu

## Co tu jest

| | |
|---|---|
| `bin/mister-new` | robi nowy rdzeń z `template/` (zmienia wszystkie nazwy, opcjonalne części, `git init`) |
| `bin/mister-sync` | uaktualnia wspólne pliki rdzenia do stanu zestawu |
| `bin/mister-doctor` | sprawdza narzędzia, obrazy dockera i MiSTera |
| `bin/mister-vscode` | przygotowuje Visual Studio Code: rozszerzenia i zadania zestawu w każdym oknie |
| `template/` | szkielet: kompletny rdzeń o nazwie MyCore; można go testować na miejscu (`cd template && make test`) |
| `parts/` | T80 (Z80), sterownik SDRAM z modelem do symulatora: zobacz [parts/README.md](parts/README.md) |
| `docs/LESSONS.pl.md` | [czego nauczyły wcześniejsze rdzenie](docs/LESSONS.pl.md) |

## Szkielet

Rdzeń zrobiony przez `mister-new` symuluje się, kompiluje i działa, zanim zmienisz w nim choć linię. Pokazuje
kolorowe pasy i kwadrat przesuwany strzałkami, gra ton, dopóki klawisz jest wciśnięty, a na pasku diagnostycznym
pokazuje kod ostatniego klawisza i sumę kontrolną wczytanego pliku. Pierwsze uruchomienie na MiSTerze sprawdza
więc klawiaturę, wczytywanie plików, obraz i dźwięk.

    Odra.sv            emu: menu (CONF_STR), hps_io, PLL. Cienkie: symulator go nie widzi
    rtl/odra.sv        maszyna, bez niczego z sys/. To uruchamia symulator
    rtl/video.sv       sygnały obrazu i pasek diagnostyczny
    core.mk            nazwa, moduł główny, zegar, identyfikator GitHub      files.qip   źródła dla Quartusa
    sim/tb.cpp         stanowisko testowe tego rdzenia (około 30 linii; reszta jest w sim/lib/mister_sim.h)
    sim/test_core.py   testy (pytest)                            sim/lib/    wspólna biblioteka symulatora
    tools/             wspólne: compile.sh report.sh mister.sh mister_keys.py strip.py release.sh make_db.py vhdl2v.sh
    tools/live_test.sh test tego rdzenia na prawdziwym MiSTerze
    CLAUDE.md          zasady pracy, dla sesji Claude
    docs/ roms/ releases/ README.md README.pl.md .vscode/

## Testy i szukanie błędów na tym komputerze

- **`make test`**: każdy test uruchamia symulator ze skryptem zdarzeń w czasie i sprawdza obraz, pasek
  diagnostyczny i linię raportu. Obrazy i logi zostają w `sim/out/`.
  `sim/obj_dir/sim --ms 300 --keys "50:a,+100:enter,+50:load:prog.bin,+100:type:PRINT 1" --png out.png`
- **`make run`**: obraz na żywo w oknie (SDL2), klawisze z klawiatury PC, F12 zapisuje `window.png`.
  Tytuł okna pokazuje prędkość względem prawdziwej maszyny (szkielet osiąga około 20%).
- **`make wave MS=200 ARGS='--from 40 --to 60 --keys 45:a'`**: przebiegi wszystkich sygnałów do
  `sim/out/wave.fst`, otwierane w GTKWave (albo Surfer). `--from`/`--to` ograniczają rozmiar pliku.
- **`make debug`**: stanowisko testowe pod gdb. Ślad procesora, log wejścia/wyjścia i podobne rzeczy wpisuje się
  w `sim.on_clock` w `sim/tb.cpp` (zobacz TRACE i IOLOG w `test_ca80.cpp` rdzenia CA80).
- **`make lint`**: ścisłe sprawdzenie Verilatorem.
- Biblioteka daje też klawisze PS/2 po nazwie, `type:tekst`, pliki tak, jak wysyła je hps_io, dźwięk do WAV
  (`--wav`) oraz model karty SD odpowiadający z opóźnieniem (`msim::SdModel`).

## Prawdziwy MiSTer

`tools/mister.sh` (przez `make status|deploy|shot|keys|put|menu`) nie ruszy MiSTera, jeśli ten nie pokazuje menu
albo właśnie tego rdzenia: MiSTer jest wspólny dla kilku sesji. `make shot` pobiera zrzut ekranu i odczytuje z
niego pasek diagnostyczny; `tools/live_test.sh` sprawdza pasek sam, więc test na żywo daje linie ok/FAIL.

## Wydanie

`make build DATE=RRRRMMDD`, test, potem `make release`: kopiuje kompilację do `releases/` (nigdy na stary plik,
nigdy przy niespełnionych czasach) i pisze `db.json` dla MiSTer Downloadera.

## Edytor

**Polecam: Visual Studio Code.** Ta praca to głównie SystemVerilog, do tego stanowisko testowe w C++, testy
w Pythonie i przebiegi, a VS Code jest edytorem, w którym wszystkie cztery rzeczy są dobrze obsłużone za darmo.
`bin/mister-vscode` przygotowuje go na komputerze (uruchom raz i ponownie po aktualizacji zestawu):

- instaluje rozszerzenia: SystemVerilog ze sprawdzaniem Verilatorem w trakcie pisania (`mshr-h.veriloghdl`),
  C++ przez clangd (`llvm-vs-code-extensions.vscode-clangd`; zestaw pisze `compile_commands.json`), Python
  z pytestem w panelu testów (`ms-python.python`, `ms-python.debugpy`), debugger stanowiska testowego
  (`vadimcn.vscode-lldb`), przebiegi w samym edytorze (`lramseyer.vaporview`), przyciski zadań na pasku stanu
  (`actboy168.tasks`);
- dodaje trzy zadania dostępne w każdym oknie: **MiSTer kit: new core** (pyta o nazwę i części, potem otwiera
  nowy rdzeń), **MiSTer kit: check this computer**, **MiSTer kit: open the kit**.

Każdy rdzeń ma własne ustawienie w `.vscode/`: każdy cel `make` jest zadaniem (Terminal > Run Task albo F1
i „Tasks: Run Task”), w grupach `sim:`, `Quartus:`, `MiSTer:`, `release:`, `kit:`. Ctrl+Shift+B buduje symulator,
„Run Test Task” uruchamia testy w symulatorze; błędy Verilatora i kompilatora C++ trafiają do panelu Problems.
Najważniejsze czynności są też przyciskami na pasku stanu u dołu okna: **Sim, Test, Run, Lint, Quartus, MiSTer,
Deploy, Shot, Live, Menu** (rdzeń dodaje własne zadaniem `core: ...`, które ma
`"options": {"statusbar": {"hide": false, "label": "..."}}`). F5 uruchamia rdzeń w oknie; pozostałe pozycje
Run and Debug służą do debugowania. Rozszerzenie z przyciskami pokazuje jako przyciski także zadania innych
projektów; jeśli tego nie chcesz, wpisz `"tasks.statusbar.default.hide": true` w ustawieniach użytkownika. `make wave` uruchomione z zadania otwiera przebiegi w VaporView.
Twój `settings.json` i skróty klawiszowe nie są ruszane.

Z żywym ekranem: pod F5 są „Run the core in a window” i „Debug the core in a window”; zadania
`sim: run in a window`, `... with this file` (wczytuje plik otwarty w edytorze, `make run FILE=...`)
i `... (make variables)` robią to samo bez debuggera. Rdzeń dodaje własne zadania do `.vscode/tasks.json`
z etykietą zaczynającą się od `core:` (wejścia z identyfikatorem zaczynającym się od `core`); `mister-sync` je
zostawia, a resztę wymienia. `launch.json` należy do rdzenia.

Formatowanie SystemVeriloga i skok do definicji daje Verible (`yay -S verible-bin`, na Macu
`brew install chipsalliance/verible/verible`).

## Więcej niż jeden komputer

Zestaw działa na Linuksie i na macOS. Quartus wymaga komputera x86-64, więc Mac albo płytka ARM wysyła
kompilację na taki komputer: wpisz jego nazwę ssh do `~/.config/mister-kit/local.mk`:

    BUILD_HOST = paul

`make build` kopiuje wtedy źródła na ten komputer, uruchamia tam Quartusa w dockerze i pobiera z powrotem plik
`.rbf` i raporty; cała reszta (symulator, testy, MiSTer) działa na komputerze, przy którym siedzisz. W tym samym
pliku może być `KIT = folder`, gdy mister-kit nie leży w `~/dev/mister-kit`. Na Macu:
`brew install verilator sdl2 pkgconf`, `python3 -m pip install --user --break-system-packages pytest`;
`bin/mister-doctor` wypisuje, czego brakuje.

**Jeśli wolisz zostać przy JetBrains: CLion.** Najlepiej debuguje stanowisko testowe w C++ (otwórz folder; czyta
`compile_commands.json`), uruchamia cele Makefile z marginesu i ma Pythona przez wtyczkę. Słabą stroną jest
SystemVerilog: nie ma wbudowanej obsługi, jest tylko wtyczka do kolorowania albo Verible przez wtyczkę LSP4IJ;
przebiegi zostają w GTKWave. PyCharm i RustRover nic do tej pracy nie dodają.

## Rdzenie starsze niż zestaw

Elwro 800 używa zestawu od 2026-12-27; Z88, CA80 i MERA-400 mają własne skrypty. Przeniesienie rdzenia nie
wymaga nowego stanowiska testowego: dodaj `core.mk`, weź `Makefile`, `tools/`, `sim/lib/` i `.vscode/`
(`mister-sync --apply`) i wskaż w `core.mk` stare stanowisko i program testów (`SIM_TB`, `TEST_CMD`, `RUN_CMD`,
`WAVE_CMD`, `SIM_EXTRA`, `SIM_DEPS_EXTRA`; reguły dla generowanych źródeł i małych stanowisk testowych idą do
`sim/gen.mk`). Rdzeń, którego wydania są w osobnym publicznym repozytorium, ustawia `RELEASE_REPO` i `DB_SCRIPTS`.
Wszystkie te zmienne wymienia `core.mk` szkieletu, razem z `CHECK_CMD`, `TEST_HELP`, `RUN_HELP`, `WAVE_HELP`,
`CLEAN_EXTRA`. Stanowisko testowe z własną pętlą główną dostaje żywe okno z `msim::Window`
w `sim/lib/mister_sim.h` (nie wymaga `Sim`). Ostrzeżenia `make lint`, które rdzeń akceptuje, idą do
`sim/lint.vlt`, według pliku i reguły. **Przeniesienie jest skończone, gdy `make check` i `make lint` przechodzą
na każdym komputerze, na którym pracuje się nad rdzeniem** (`make check`: narzędzia, symulator, krótkie testy);
w opisie commitu napisz, gdzie je uruchomiono. To samo dotyczy `tools/live_test.sh` rdzenia: uruchom go raz na
prawdziwym MiSTerze i obejrzyj obrazy przed commitem (pierwszy test Elwro pisał w BASIC-u źle, a mimo to
zgłaszał „ok”).

## Wspólny MiSTer

`deploy`, `keys`, `put`, `live` i `menu` działają tylko wtedy, gdy MiSTer pokazuje menu albo ten sam rdzeń,
a `shot` tylko wtedy, gdy działa ten sam rdzeń. Sesje używające zestawu dodatkowo zajmują MiSTera: pierwsze
z tych poleceń zostawia na nim `/tmp/mister-kit.lock` (rdzeń@komputer), `make menu` go usuwa, a zajęcie przez
inną sesję młodsze niż 4 godziny zatrzymuje polecenia. `make status` pokazuje jedno i drugie. Rdzenie
z własnymi skryptami nie znają tego zajęcia. `FORCE=1` omija wszystko; używaj tylko wtedy, gdy MiSTer jest twój.

## Sprawdzone

W symulatorze i na tym komputerze (2026-12-27): `mister-new` (także z `--with t80,sdram`), 8 testów szkieletu,
lint, zapis przebiegów, okno (na ukrytym ekranie X, z klawiszami), `mister-doctor`, `mister-sync`, model karty SD (blok odczytany i blok zapisany z powrotem przez moduł testowy), skrypty wgrywania
na atrapie MiSTera (odmawiają, gdy działa inny rdzeń) oraz
kompilacja szkieletu Quartusem z raportem czasowym.
Na prawdziwym MiSTerze (2026-12-27): `make status`, `deploy`, `shot`, `keys`, `menu` i `make live` ze szkieletem
(3 sprawdzenia paska diagnostycznego na zrzutach ekranu przeszły; kwadrat przesuwał się strzałkami). Dźwięku nikt nie słuchał.
Nie sprawdzone na MiSTerze: `make put`, wczytanie pliku przez menu OSD, boot.rom.
Na Macu (rachel, 2026-12-27): `mister-doctor`, `mister-new --with t80,sdram` (GHDL w dockerze pod emulacją),
8 testów, lint, `make status` oraz `make build` przez `BUILD_HOST` (kopiowanie, Quartus na paulu, pobranie
i raport zadziałały; sam Quartus nie miał nic do ponownej kompilacji, bo paul kompilował wcześniej te same źródła).
VS Code: rozszerzenia zainstalowane na obu komputerach; na paulu lista zadań była widziana w VS Code (wszystkie
zadania szkieletu i trzy zadania użytkownika). Nie wypróbowane: uruchamianie zadań i debuggera z VS Code, VS Code
na Macu poza instalacją rozszerzeń, `make run` i `make debug` na Macu.
Druga runda (2026-12-27, po tym jak sesja Elwro wypróbowała każdy cel na Macu): `msim::Window` w oknie na
ukrytym ekranie na paulu (klawisze dochodzą, F12 zapisuje obraz); zajmowanie MiSTera na atrapie (druga sesja
odrzucona, stare zajęcie zastąpione, dwie sesje naraz: jedna wygrywa, `menu` zwalnia); `keys` z cudzysłowami
w tekście; `make check`; `mister-sync` zachowujący zadania `core:`. Na prawdziwym MiSTerze w tej rundzie
uruchomiono tylko `status` i odmowy, bo działały inne rdzenie. Nie wypróbowane: `msim::Window` na Macu, nowe
konfiguracje F5 w VS Code.
Trzecia runda (2026-12-27, na Macu, ze szkieletem i rdzeniem Elwro): `make check`, `make lint` i `make run`
szkieletu; `msim::Window` na macOS, w szkielecie i we własnej pętli głównej Elwro z obrazem zmieniającym rozmiar
(klawisze ze skryptu; nikt nie pisał ręcznie); `make live` z Elwro na prawdziwym MiSTerze, pierwsze prawdziwe
użycie rezerwacji; dodano przyciski na pasku stanu i zainstalowano rozszerzenie. Nie wypróbowane: klikanie
przycisków i F5 w VS Code.
Wcale nie sprawdzone: `db.json` z prawdziwym repozytorium GitHub i Downloaderem.

## Licencja

GPL-3.0 ([LICENSE](LICENSE)). Procesor T80 w `parts/T80` ma licencję w stylu BSD, a szkielet MiSTera w
`template/sys` własne noty: zob. nagłówki plików.
