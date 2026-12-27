# Wnioski z rdzeni Elwro 800, Z88, CA80 i MERA-400

[English](LESSONS.md)

Rzeczy, które raz kosztowały czas. Każda ma swoje miejsce w zestawie, żeby nie kosztowała go drugi raz.

## Projekt
- **Jeden zegar i sygnały zezwolenia.** Każdy rdzeń działa na jednym zegarze z PLL; wolniejsze części używają
  zezwoleń (clock enable). Dzielony zegar psuje analizę czasową i symulację.
- **Maszyna osobno, MiSTer osobno.** `rtl/<rdzeń>.sv` nie wie nic o `sys/`; `emu` tylko łączy. Symulator
  uruchamia samą maszynę, więc to, co siedzi w `emu`, sprawdza się dopiero na prawdziwym MiSTerze. `emu` ma być cienkie.
- **T80:** przy pierwszym pobraniu rozkazu po resecie `IORQ_n` jest niskie razem z `MREQ_n`. Potwierdzenie
  przerwania = IORQ i M1 *oraz MREQ_n wysokie*. Rejestry zmieniają się tylko na zezwoleniach: ograniczenie multicycle.
- **Płytki SDRAM biorą DQMH/DQML z `SDRAM_A[12:11]`**, nie z pinów DQM. Maski bajtów trzeba tam podać w rozkazie
  READ/WRITE (0 przy odczycie), inaczej każdy zapis bajtu niszczy drugi bajt słowa.
  Zwykłe taktowanie: `SDRAM_CLK` = odwrócony zegar przez `altddio_out`, nCS = 0, CKE = 1, CAS latency 2.
- **boot.rom przychodzi w czasie resetu** (`ioctl_index` 0): logika, która go zapisuje, musi działać przy aktywnym resecie.
- **Ustawienia menu leżą w `config/<NAZWA>.CFG`** na karcie. Test musi usunąć ten plik, żeby zacząć od wartości
  domyślnych. Po resecie z OSD stara konfiguracja zostaje w pamięci; zmienioną wczyta dopiero ponowne załadowanie rdzenia.

## Symulacja
- **Model, który odpowiada natychmiast, ukrywa błędy.** Modele karty SD i SDRAM w zestawie odpowiadają z
  opóźnieniem i wcześnie zabierają dane, tak jak prawdziwe układy.
- **Obraz to ostatnia pełna ramka**, a nie stan z końca przebiegu: przebieg ma trwać o jedną ramkę dłużej niż
  zdarzenie, które chcesz zobaczyć (`sim/test_core.py`, test_keyboard).
- **Sygnały wewnętrzne** czyta się przez `t->rootp->rdzen__DOT__sygnal`. Verilator może sygnał usunąć przy
  optymalizacji: oznacz go `/* verilator public */`. Projekt na poziomie bramek ze sprzężeniami (procesor MERA-400)
  buduj z `--public-flat-rw` (`SIM_VFLAGS` w `core.mk`): bez tego pętle rozwiązują się inaczej i testy nie przechodzą.
- **Porównuj z emulatorem**, jeśli istnieje (MERA-400 z em400: ten sam program, te same klawisze, ten sam wynik).
- **Verilator nie czyta VHDL:** zamień przez GHDL (`tools/vhdl2v.sh`); Quartus dalej używa VHDL.
- **Ścieżki w `$readmemh`** Quartus liczy od folderu projektu, więc symulator zawsze startuje z folderu projektu
  (robią to Makefile i `simtest.py`).

- **Wątki Verilatora nie pomagają przy projekcie tej wielkości**: model Elwro (Z80 z układami) liczył 100 klatek
  14 s na jednym wątku, 17 s z `--threads 2` i 20 s z `--threads 4` (Apple M). Powolny model w oknie ratuje
  zapisany stan po starcie (`--savable`), tworzony od nowa, gdy symulator jest nowszy niż plik.
- **Rdzeń przeniesiony z Linuksa może się gdzie indziej nie skompilować**: wywołania tylko linuksowe
  (`SOCK_NONBLOCK`, `SOCK_CLOEXEC`, `accept4`) zatrzymały symulator Elwro na macOS, choć wszystkie narzędzia
  były. Wykrywa to `make check` na każdym komputerze; `mister-doctor` sprawdza tylko narzędzia.

## Kompilacja
- **Nigdy nie dodawaj plików w oknie Quartusa**: przepisuje `.qsf`. Źródła wpisuje się ręcznie do `files.qip`.
- **Kompiluj kopię.** Dwie kompilacje w jednym folderze psują sobie `.qsf`; `tools/compile.sh` kopiuje projekt
  do `~/.cache/<nazwa>-build` i pozwala na jedną kompilację rdzenia naraz.
- **Sprawdzaj czasy po każdej kompilacji.** `make build` wypisuje najgorszy zapas i zwraca 3, gdy jest ujemny;
  `make release` takiej kompilacji nie przyjmie.
- Pełna kompilacja trwa 10-30 minut w pojedynkę, a dużo dłużej, gdy kilka idzie naraz (szkielet kompilował się
  80 minut obok czterech innych na 16 rdzeniach): najpierw testuj w symulatorze i nie puszczaj kompilacji razem.

## Prawdziwy MiSTer
- **Jest wspólny.** Przed załadowaniem rdzenia `/tmp/CORENAME` musi mówić `MENU` (narzędzia to sprawdzają);
  po pracy wróć do menu (`make menu`); plików innych rdzeni nie ruszaj.
- **Polecenia:** `echo "load_core <rbf>" > /dev/MiSTer_cmd`, `echo screenshot > /dev/MiSTer_cmd`. Kolejka FIFO
  powstaje od nowa przy każdym ładowaniu rdzenia: piszący nie może się na niej zablokować.
- **Zrzuty ekranu nie pokazują OSD.** Menu obsługuje się na ślepo przez `make keys`: `{f12}` otwiera je z kursorem
  na pierwszej linii; w przeglądarce plików kursor nie stoi na pierwszym pliku, wpisz pierwszą literę nazwy.
  Czy obraz jest zamontowany, pokaże `ls -la /proc/$(pidof MiSTer)/fd`.
- **Pasek diagnostyczny** (`rtl/video.sv`, `tools/strip.py`): 40 sygnałów jako kolorowe kwadraty u góry obrazu,
  odczytywane ze zrzutu ekranu. Najtańszy analizator stanów; przed wydaniem wyłącz go domyślnie.
- **ROM-y samotestujące:** mały program, który sprawdza pamięć albo urządzenie i pokazuje wynik na ekranie,
  znajduje błędy sprzętu szybciej niż oryginalny system (Z88: `tools/selftest`).
- **Karta jest wolna** (około 7 MB/s, exFAT): duże pliki kopiuj w tle dużymi blokami
  (`curl | dd bs=16M oflag=direct`). exFAT gubi kropkę na końcu nazwy.
- Główny system plików jest tylko do odczytu: logi idą do `/tmp`.

## Repozytorium i wydanie
- **Żadnych ROM-ów ani cudzych programów w repozytorium.** `boot.rom` z karty SD; skrypt `get_<nazwa>_*.sh`
  pobiera z ustalonego commita, sprawdza sumę i nigdy nie zastępuje istniejącego pliku. Sprawdź licencję każdego
  pożyczonego modułu (kod taśmy na GPL-3 zrobił z rdzenia Elwro GPL-3).
- **Wydanego `.rbf` nigdy się nie zastępuje**: nowa data, nowy plik; `tools/make_db.py` pisze `db.json` dla
  Downloadera; identyfikator w nim nigdy się nie zmienia. `downloader_<NAZWA>_MiSTer.ini` to plik dla użytkowników.
- **Rejestracja** nowego rdzenia: e-mail na newcores@misterfpga.org, wysyła autor
  (wzory: `docs/registration-email.txt` w rdzeniach CA80, Z88 i MERA-400).
- Zawsze zapisuj, co sprawdzono w symulacji, co na prawdziwym MiSTerze, a czego wcale.
