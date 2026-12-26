# Gdynia do Assetto Corsa EVO

![Gdynia, widok na Skwer Kościuszki](obrazy/gdynia.jpg)

> **Wersja testowa.** Instalacja, przejazd do mety i odinstalowanie udały się w prawdziwej grze, ale tylko na jednym komputerze. Instalator zmienia plik gry `content.kspkg`, więc używaj go tylko, jeśli umiesz przywrócić pliki gry w Steamie.

Śródmieście Gdyni jako trasa do Assetto Corsa EVO. Startujesz na molo przy Skwerze Kościuszki, meta jest na Polance Redłowskiej. Liczy się czas, a drogę wybierasz sam: proponowana ma 3,8 km, a ulic do jazdy jest około 25 km.

Mod jest nieoficjalny i niekomercyjny. Nie pochodzi od KUNOS Simulazioni ani od miasta Gdynia. Nazwy i logo firm na szyldach należą do ich właścicieli i pokazują tylko, jak wygląda ulica. Firmy nie są związane z modem.

## Pobieranie

Gotowa paczka pojawi się w [wydaniach (Releases)](../../releases). Pobierz stamtąd plik `Gdynia-…zip`. Przycisk „Code > Download ZIP” pobiera tylko instalator i opis, bez trasy.

## Wymagania

- Assetto Corsa EVO na Steamie. Numer sprawdzonej wersji gry jest w opisie wydania.
- Windows 10 lub 11.
- Około 5 GB wolnego miejsca na czas instalacji, potem około 2 GB.

## Instalacja

1. Rozpakuj całe archiwum do zwykłego folderu.
2. Zamknij grę.
3. Kliknij dwukrotnie `ZAINSTALUJ.cmd`. Windows może ostrzec o nieznanym wydawcy.
4. Uruchom grę ze Steama, wybierz **Time Attack** i trasę **Trojmiasto Gdynia**.

Nową wersję instalujesz tak samo, bez usuwania starej.

## Co instalator zmienia w grze

- Kopiuje mod do `Saved Games\ACE\mods`. Jeśli są tam już inne pliki o tych samych nazwach, przenosi je do `Saved Games\ACE\mods_kopia_gdynia` i oddaje przy odinstalowaniu.
- Dopisuje trasę do listy torów na końcu pliku gry `content.kspkg`. Niczego w nim nie nadpisuje, a `ODINSTALUJ.cmd` przywraca plik do poprzedniej treści.

Bez tego wpisu gra nie pokazuje dodanych tras. [Regulamin gry](https://store.steampowered.com/eula/3058630_eula_0) nie pozwala zmieniać jej plików bez zgody KUNOS, więc instalujesz mod na własną odpowiedzialność.

**Zanim zagrasz online, uruchom `ODINSTALUJ.cmd`.**

## Gdy coś nie działa

| Problem | Co zrobić |
|---|---|
| Trasy nie ma na liście | Uruchom `SPRAWDZ.cmd`. Po aktualizacji gry uruchom `ZAINSTALUJ.cmd` jeszcze raz. |
| Windows nie pozwala zmienić pliku gry | Kliknij plik `.cmd` prawym przyciskiem i wybierz „Uruchom jako administrator”. |
| Instalator nie znajduje gry | Wklej ścieżkę folderu `Assetto Corsa EVO`, gdy o nią zapyta. |
| Odinstalowanie się nie udaje | Steam > gra > Właściwości > Zainstalowane pliki > Sprawdź spójność plików gry. |

## Znane ograniczenia

- Trasa nie ma limitów toru, więc gra nie karze za ścinanie. Do dziennika gry trafia przez to dużo wpisów „No simulated reference found”. W jeździe nie przeszkadzają.
- W mieście nie ma ruchu ulicznego.

Błędy trasy zgłaszaj w zakładce [Issues](../../issues), najlepiej ze zrzutem ekranu i nazwą ulicy.

## Źródła i licencje

Lista źródeł jest w [ZRODLA.md](ZRODLA.md). Skrypty są na licencji [MIT](LICENSE), a model trasy na [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.pl).

## English

**Test version.** Install, a full run and uninstall worked in the real game, but only on one computer so far.

Fan-made street track of central Gdynia, Poland, for Assetto Corsa EVO. Download the zip from [Releases](../../releases), extract it, close the game and run `ZAINSTALUJ.cmd` (install). The track appears as **Trojmiasto Gdynia** in Time Attack. The installer appends a track-list entry to the end of the game's `content.kspkg`, which the game's EULA does not permit without KUNOS's consent, so use it at your own risk. `ODINSTALUJ.cmd` (uninstall) restores the file. Uninstall before playing online.
