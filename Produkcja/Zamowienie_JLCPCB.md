# JLCPCB · GottaGoFaZt3r 512 MB · ALFA 0.2

Do wyceny i wykonania gołego laminatu wgraj [JLCPCB_GottaGoFaZt3r_512MB_ALFA_0_2.zip](JLCPCB_GottaGoFaZt3r_512MB_ALFA_0_2.zip). Archiwum zawiera 11 warstw Gerber X2, plik Gerber Job i dwa pliki Excellon. Pusty plik NPTH jest zgodny z projektem.

| Parametr | Wartość |
|---|---|
| Rodzaj | Pojedyncza płytka FR-4, frezowana |
| Laminat | 6 warstw, gotowa grubość 1,60 mm |
| Miedź | Zewnętrzna 1 oz, wewnętrzna 0,5 oz |
| Warstwy od góry | F.Cu, In1.Cu GND, In2.Cu sygnały, In3.Cu sygnały, In4.Cu 3,3 V, B.Cu |
| Wymiary po środku linii frezowania | 129,24 × 81,80 mm |
| Wykończenie prototypu | ENIG, zielona soldermaska, biały nadruk obustronny |
| Złącze Zorro III CN1 | Wybrać Gold Fingers i fazę 45° po obu stronach dolnej krawędzi ze stykami |
| Wiercenia | Przelotowe, minimum 0,30 mm, 431 otworów metalizowanych |
| Test elektryczny | Flying probe |
| Montaż | C1 i J1 przewlekane. CN1 stanowi część laminatu |

W podglądzie CAM rozpoznasz właściwą krawędź po 50 prostokątnych stykach z każdej strony. Odstęp końców miedzi od jej linii środkowej wynosi 1,121 mm. Duże wspólne okno soldermaski po każdej stronie jest celowe. Linie wymiarowe na warstwie User.Drawings służą do dokumentacji. Profil produkcyjny zawiera sam zamknięty obrys.

**Uwaga dla wykonawcy (order remark)**  
Single 6-layer 1.60 mm FR-4 Zorro III card. ENIG. Apply a 45-degree bevel on both faces of the straight CN1 contact edge only (50 fingers per side). Use the supplied common mask openings and preserve the contact pitch.

## Montaż SMD

Dla montażu automatycznego dołącz [BOM](BOM_SMD_ALFA_0_2.csv) i [CPL](CPL_SMD_ALFA_0_2.csv). Te pliki opisują te same 96 pozycji, w tym 26 na górze i 70 na spodzie. Współrzędne w milimetrach mają wspólny początek z Gerberami. Przy zakupie części w JLCPCB trzeba dobrać kody LCSC do konkretnych MPN. Po doborze porównaj w podglądzie montażu pin 1 układów U6 i U7–U14 oraz położenie X1 z [rysunkiem montażowym](../Dokumentacja/Montaz_512MB.pdf). Orientację w bibliotece montażowej zatwierdza się dla wybranego komponentu. Pełna [obsada karty](../Dokumentacja/Obsada.csv) obejmuje również części do montażu ręcznego.

## Status uruchomienia

KiCad ERC i DRC z kontrolą zgodności schematu przeszły dla ALFA 0.2. Niezależny od eksportera odczyt Gerberów i Excellona potwierdził liczbę warstw, grubość z pliku Job, geometrię styków i wszystkie wiercenia. Weryfikacja producenta pozostaje częścią obsługi zlecenia.

Do decyzji o lutowaniu serii próbnej istotny jest jeszcze wynik cpldfit i raport czasowy dla XC95144XL-10TQG100C oraz oscylatora 66,667 MHz. Prototyp wymaga testu fizycznego z ośmioma kośćmi SDRAM. [Instrukcja budowania JED](../README.md#odtworzenie-testów-i-wsadu)

Warunki technologiczne · [JLCPCB PCB capabilities](https://jlcpcb.com/capabilities/pcb-capabilities/) i [JLCPCB Gold Fingers](https://jlcpcb.com/help/article/jlcpcb-gold-fingers).
