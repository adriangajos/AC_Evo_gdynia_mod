# Jak zrobić nowe wydanie

1. Przekonwertuj **publiczną** wersję modelu (bez herbu miasta, z własnym obrazkiem do menu) i sprawdź ją w grze.
2. Dopisz zmiany w `ZMIANY.md`.
3. Złóż paczkę. Skrypt przerywa pracę, gdy w trasie jest plik gry, prywatna ścieżka albo gdy archiwum przekracza 2 GiB:

       python narzedzia/spakuj.py trojmiasto_gdynia.kspkg trojmiasto_gdynia.trackmod.json 0.16 <min x> <min z> <bok>

4. Zainstaluj paczkę z archiwum na swoim komputerze, przejedź do mety i odinstaluj.
5. Na GitHubie: Releases > Draft a new release, znacznik `v0.16`, dodaj plik zip i wpisz sumę SHA-256 oraz sprawdzoną wersję gry.

Repo ma stałą nazwę, a numer wersji jest tylko w wydaniu. Trasy nie dodawaj do historii repo: `.gitignore` ją pomija.
