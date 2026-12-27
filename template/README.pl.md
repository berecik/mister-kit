# MyCore dla MiSTer FPGA

[English](README.md)

Rdzeń MyCore dla [MiSTer FPGA](https://github.com/MiSTer-devel). *Tu opis maszyny.*

## Co działa

*Co sprawdzono w symulatorze, co na prawdziwym MiSTerze, a czego wcale.*

## ROM

W repozytorium nie ma żadnego ROM-u, zobacz [roms/README.pl.md](roms/README.pl.md). Wgraj go na kartę SD jako
`games/MyCore/boot.rom`.

## Instalacja

Skopiuj `releases/MyCore_RRRRMMDD.rbf` do `_Computer` na karcie SD albo połóż
[downloader_MyCore_MiSTer.ini](downloader_MyCore_MiSTer.ini) obok `downloader.ini` i uruchom downloader.

## Budowanie i testy

Potrzebne: Verilator, Python z pytest i Docker dla Quartusa 17.0.2 (`make help` pokazuje wszystko):

    make test      # testy w symulatorze, obrazy w sim/out/
    make run       # rdzeń w oknie, klawisze z klawiatury PC
    make build     # build/MyCore_RRRRMMDD.rbf i raport czasowy
    make deploy    # kopiuje na MiSTera (ssh mister) i uruchamia

## Licencja

GPL-3.0 lub nowsza. `sys/` to framework MiSTera (z własnymi licencjami w środku).
