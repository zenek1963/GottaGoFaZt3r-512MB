# GottaGoFaZt3r 512 MB · RetroZen ALFA 0.2

Jedna karta Zorro III z 512 MiB Fast RAM dla Amigi 3000 i 4000, oparta na projekcie Matthew Harluma (LIV2). Osiem lutowanych pamięci Alliance AS4C32M16SC-7TIN tworzy cztery pary. Każda para pracuje na magistrali 32-bitowej i mieści 128 MiB. Na PCB zachowano raster i rozmieszczenie styków złącza krawędziowego i położenie elementów oryginalnego interfejsu Zorro. Płytkę przedłużono o 29 mm w kierunku przeciwległym do złącza.

**Prototyp do testów · ALFA 0.2.** Przygotowano pliki do wykonania gołego PCB w JLCPCB. KiCad 10.0.8 zgłosił zero naruszeń ERC i DRC, zero przerw oraz pełną zgodność PCB ze schematem. Sprawdzone zostały wszystkie 81 przypisań UCF. Symulacja obejmuje deklarację i adresowanie 512 MiB. Dopasowanie CPLD w Xilinx ISE 14.7, raport czasowy przy 66,667 MHz i próby na rzeczywistej Amidze pozostają otwarte. Wydanie zawiera źródła wsadu.

[Pobierz Gerbery i wiercenia](Produkcja/JLCPCB_GottaGoFaZt3r_512MB_ALFA_0_2.zip) · [Ustawienia JLCPCB](Produkcja/Zamowienie_JLCPCB.md) · [Rysunek montażowy obu stron](Dokumentacja/Montaz_512MB.pdf)

W ALFA 0.2 poprawiono odstępy w gęstej części SDRAM, lokalne szerokości ścieżek i średnice przelotek, czytelność nadruku, odstęp styków od fazy i wymiar na rysunku mechanicznym. Ujednolicono grubość PCB w pliku źródłowym, modelu warstw i Gerber Job do 1,6 mm.

## Karta w 3D

| Góra · 28 elementów | Spód · 70 elementów |
|:---:|:---:|
| [![Góra karty z ośmioma kośćmi SDRAM](Dokumentacja/3D/GottaGoFaZt3r_512MB_ALFA_0_2_gora.png)](Dokumentacja/3D/GottaGoFaZt3r_512MB_ALFA_0_2_gora.png) | [![Spód karty od strony lutowania](Dokumentacja/3D/GottaGoFaZt3r_512MB_ALFA_0_2_spod.png)](Dokumentacja/3D/GottaGoFaZt3r_512MB_ALFA_0_2_spod.png) |

Oba widoki wykonano z pliku PCB ALFA 0.2. Model do obracania zawiera wszystkie 98 montowanych elementów i styki krawędziowe Zorro III. [Pobierz model GLB](https://raw.githubusercontent.com/zenek1963/GottaGoFaZt3r-512MB/main/Dokumentacja/3D/GottaGoFaZt3r_512MB_ALFA_0_2.glb)

## Pliki

| Gdzie | Co zawiera |
|---|---|
| Hardware/Z3RAM512.kicad_pro | Projekt do otwarcia w KiCadzie, wraz ze schematem, PCB i lokalnymi bibliotekami |
| Dokumentacja/Schemat_512MB.pdf | Jednoarkuszowy schemat do powiększania |
| Dokumentacja/Montaz_512MB.pdf | Rozmieszczenie elementów po obu stronach płytki, spód oglądany od strony lutowania |
| Dokumentacja/Obsada.csv | Obsada i ilości, z oznaczeniem pamięci i stabilizatora |
| RTL | Źródła Verilog, przypisania pinów UCF i Makefile dla Xilinx ISE 14.7 |
| Testy i Weryfikacja | Test magistrali Zorro, kontrola danych i masek bajtowych oraz wyniki ERC, DRC i syntezy |

## Jak karta adresuje pamięć

AutoConfig Zorro III zgłasza jeden obszar 512 MiB w pełni obsadzonej pamięci. Adres bazowy przydziela system. Kontroler rejestruje A28 z przełączanej linii AD28 przy opadającym zboczu /FCS. A28 wybiera dolną lub górną połowę karty. A26 wybiera parę w tej połowie, a A27 stanowi starszy bit kolumny. Z tego powodu pojedyncza para obejmuje dwa przedziały po 64 MiB oddalone od siebie o 128 MiB.

| Wyjście CPLD | Pin U6 | D15–D0 | D31–D16 | A28 | A26 |
|---|---:|---|---|---:|---:|
| /CS0 | 35 | U9 | U7 | 0 | 1 |
| /CS1 | 60 | U10 | U8 | 0 | 0 |
| /CS2 | 34 | U13 | U11 | 1 | 1 |
| /CS3 | 33 | U14 | U12 | 1 | 0 |

Wsad nowego wariantu zakłada pełną obsadę ośmiu układów 32M × 16. Zmiana liczby lub organizacji kości wymaga dostosowania deklaracji AutoConfig i kontrolera. Identyfikatory producenta 5194 oraz produktu 3 odziedziczono po LIV2 na potrzeby prototypu. Ta odmiana prototypowa używa identyfikatora projektu bazowego. Osobny identyfikator odmiany pozostaje do uzgodnienia z LIV2 i rejestrem OAHR.

## PCB i zasilanie

PCB ma sześć warstw i klasyczne przelotki przelotowe. Kolejność od góry to sygnały, GND, sygnały, sygnały, 3,3 V i sygnały. Nominalna grubość modelu wynosi 1,6 mm. Dla prototypu przyjęto ENIG i fazę 45° na krawędzi CN1. Obrys mierzony po osi Edge.Cuts wynosi około 129,24 × 81,80 mm.

U1 to TLV1117LV33DCYR w SOT-223. Pracuje z istniejącymi kondensatorami ceramicznymi. Każdy z czterech dodatkowych SDRAM ma siedem kondensatorów 100 nF. Kontroler wykonuje odświeżanie kolejno dla każdej pary, co rozkłada obciążenie w czasie. Na prototypie trzeba sprawdzić wahania 3,3 V przy najdalszej pamięci, prąd ze slotu i temperaturę U1 podczas długiego testu. Przy prądzie 0,5 A i zasilaniu 5 V sam stabilizator rozprasza około 0,85 W.

## Odtworzenie testów i wsadu

Polecenia uruchamia się z głównego katalogu pakietu.

```sh
kicad-cli sch erc --exit-code-violations Hardware/Z3RAM512.kicad_sch
kicad-cli pcb drc --schematic-parity --exit-code-violations Hardware/Z3RAM512.kicad_pcb
python3 Testy/sprawdz_polaczenia.py
make -C RTL sim
```

Ostatnie polecenie wymaga Icarus Verilog i programu vvp. Test na zewnętrznych pinach kontrolera obejmuje dwa adresy bazowe, dolną i górną granicę okna, 34 adresy z odczytem w odwrotnej kolejności, maski bajtowe, zachowanie danych przy odczycie, inicjalizację, odświeżanie czterech par, zwalnianie magistrali i komendę Shut Up. Model pamięci zapisuje słowa pod kluczem z fizycznych sygnałów wyboru pary, banku, wiersza i kolumny.

Po skonfigurowaniu środowiska Xilinx ISE 14.7 z obsługą XC9500XL trzy polecenia wykonują dopasowanie, analizę czasową i zapis wsadu.

```sh
make -C RTL fit
make -C RTL timing
make -C RTL all
```

Wybrany układ to XC95144XL-10TQG100C. Fitter powinien potwierdzić zasoby i wszystkie wyprowadzenia UCF, w tym P33 i P34. Raport czasowy wymaga sprawdzenia dla okresu 15 ns, ścieżek do wyjść SDRAM i wejść asynchronicznych. Po pomyślnym wykonaniu narzędzie hprep6 zapisuje RTL/build/Z3RAM512.jed. Etap producenta pozostaje do wykonania. Dołączony log Yosys obejmuje syntezę ogólną, a symulacja Icarus sprawdza m.in. stany wysokiej impedancji magistrali.

Przy pierwszym uruchomieniu sprzętowym sprawdzić osobno enumerację i liczbę bajtów Fast RAM, wzorce adresowe po obu stronach granicy 256 MiB oraz pełne 512 MiB w Amiga Test Kit. Oscyloskopem sprawdzić MEMCLK, czasy sygnałów względem zegara przy najbliższym i najdalszym SDRAM oraz jakość zasilania. Przetestować zimny start, reset i współpracę z drugą kartą AutoConfig.

## Autorstwo i źródła

Pierwowzór sprzętu i RTL · Matthew Harlum (LIV2), [GottaGoFaZt3r](https://github.com/LIV2/GottaGoFaZt3r/tree/4cb92d007ffff7895c98198e27037bd49a719b40). Adaptacja RetroZen z 2026 r. obejmuje schemat i PCB 512 MiB, cztery sygnały wyboru pamięci, 512-MiB AutoConfig, sterowanie SDRAM oraz testy. Projekt pochodny jest udostępniony na warunkach CC BY-SA 4.0 zgodnie z LICENSE.md. Elementy bibliotek KiCad pochodzące z projektu bazowego zachowują warunki biblioteki KiCad. [Licencja bibliotek KiCad](https://www.kicad.org/libraries/license/)

Dokumentacja producentów i magistrali · [Alliance AS4C32M16SC](https://www.alliancememory.com/wp-content/uploads/AllianceMemory_512M-SDRAM_Cdie_AS4C16M32SC-AS4C32M16SC-AS4C64M8SC-7TIN_Sept2018_rev1.0.pdf), [TI TLV1117LV](https://www.ti.com/lit/ds/symlink/tlv1117lv.pdf), [specyfikacja Zorro III w repozytorium LIV2](https://github.com/LIV2/GottaGoFaZt3r/blob/4cb92d007ffff7895c98198e27037bd49a719b40/Docs/Datasheets/Zorro_III_Bus_Specification.pdf).
