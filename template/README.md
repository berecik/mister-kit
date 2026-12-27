# MyCore for MiSTer FPGA

[Polski](README.pl.md)

MyCore core for the [MiSTer FPGA](https://github.com/MiSTer-devel). *Describe the machine here.*

## What works

*What was tested in the simulator, what on a real MiSTer, what not at all.*

## ROM

No ROM is stored in this repository, see [roms/README.md](roms/README.md). Put it on the SD card as
`games/MyCore/boot.rom`.

## Install

Copy `releases/MyCore_YYYYMMDD.rbf` to `_Computer` on the SD card, or add
[downloader_MyCore_MiSTer.ini](downloader_MyCore_MiSTer.ini) next to `downloader.ini` and run the downloader.

## Build and test

Needs Verilator, Python with pytest, and Docker for Quartus 17.0.2 (`make help` lists everything):

    make test      # simulator tests, pictures in sim/out/
    make run       # the core in a window, keys from the PC keyboard
    make build     # build/MyCore_YYYYMMDD.rbf and the timing report
    make deploy    # copy to the MiSTer (ssh mister) and start

## Licence

GPL-3.0 or later. `sys/` is the MiSTer framework (its own licences inside).
