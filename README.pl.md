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

**Polecam: Visual Studio Code** (`sudo pacman -S code`). Ta praca to głównie SystemVerilog, do tego stanowisko
testowe w C++, testy w Pythonie i przebiegi, a VS Code jest edytorem, w którym wszystkie cztery rzeczy są dobrze
obsłużone za darmo: SystemVerilog ze sprawdzaniem Verilatorem w trakcie pisania (`mshr-h.veriloghdl`), C++ przez
clangd (zestaw pisze `compile_commands.json`), pytest w panelu testów, przebiegi w samym edytorze
(`lramseyer.vaporview` otwiera `sim/out/wave.fst`), debugger stanowiska testowego (`vadimcn.vscode-lldb`) i każdy
cel `make` jako zadanie (Ctrl+Shift+B = kompilacja Quartusem, „Run Test Task” = testy w symulatorze). Szkielet
ma to ustawienie w `.vscode/`; po otwarciu folderu VS Code sam proponuje instalację polecanych rozszerzeń.
Formatowanie SystemVeriloga i skok do definicji daje Verible: `yay -S verible-bin`.

*Pliki `.vscode/` są napisane ręcznie i sprawdzone jako poprawny JSON, ale nie wypróbowane w samym VS Code.*

**Jeśli wolisz zostać przy JetBrains: CLion.** Najlepiej debuguje stanowisko testowe w C++ (otwórz folder; czyta
`compile_commands.json`), uruchamia cele Makefile z marginesu i ma Pythona przez wtyczkę. Słabą stroną jest
SystemVerilog: nie ma wbudowanej obsługi, jest tylko wtyczka do kolorowania albo Verible przez wtyczkę LSP4IJ;
przebiegi zostają w GTKWave. PyCharm i RustRover nic do tej pracy nie dodają.

## Cztery wcześniejsze rdzenie

Mają własne skrypty i zestaw ich nie rusza. Przeniesienie rdzenia oznacza: dodać `core.mk`, wziąć `Makefile`,
`tools/` i `sim/lib/` (`mister-sync --apply`) i przepisać jego stanowisko testowe na `mister_sim.h`.

## Sprawdzone

W symulatorze i na tym komputerze (2026-12-27): `mister-new` (także z `--with t80,sdram`), 8 testów szkieletu,
lint, zapis przebiegów, okno (na ukrytym ekranie X, z klawiszami), `mister-doctor`, `mister-sync`, model karty SD (blok odczytany i blok zapisany z powrotem przez moduł testowy), skrypty wgrywania
na atrapie MiSTera (odmawiają, gdy działa inny rdzeń) oraz
kompilacja szkieletu Quartusem z raportem czasowym.
Na prawdziwym MiSTerze (2026-12-27): `make status`, `deploy`, `shot`, `keys`, `menu` i `make live` ze szkieletem
(3 sprawdzenia paska diagnostycznego na zrzutach ekranu przeszły; kwadrat przesuwał się strzałkami). Dźwięku nikt nie słuchał.
Nie sprawdzone na MiSTerze: `make put`, wczytanie pliku przez menu OSD, boot.rom.
Wcale nie sprawdzone: ustawienie `.vscode/` w samym VS Code, `db.json` z prawdziwym repozytorium GitHub i Downloaderem.
