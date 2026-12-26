# Instalator moda "Gdynia" do Assetto Corsa EVO. Dziala na Windows 10/11, niczego wiecej nie trzeba instalowac.
#   ZAINSTALUJ.cmd    kopiuje mod do Saved Games\ACE\mods i dopisuje trase do listy torow gry
#   ODINSTALUJ.cmd    usuwa trase z listy i pliki moda; plik gry wraca do poprzedniej dlugosci i tresci
#   SPRAWDZ.cmd       tylko pokazuje stan, niczego nie zmienia
# Lista torow jest w pliku gry content.kspkg. Instalator nie nadpisuje zadnej jego czesci: dopisuje na koncu ok. 65 MB
# (3 tabele i nowy spis tresci), a odinstalowanie ten koniec obcina.
# Pliki o tych samych nazwach, ktorych nie wgral ten instalator, trafiaja do folderu mods_kopia_gdynia i wracaja przy odinstalowaniu.
param(
    [ValidateSet('zainstaluj', 'odinstaluj', 'sprawdz')][string]$Co = 'sprawdz',
    [string]$Gra = '',      # folder gry, gdy instalator sam go nie znajdzie
    [string]$Mody = '',     # folder modow, domyslnie Saved Games\ACE\mods
    [string]$Stan = ''      # folder na notatke potrzebna do cofniecia
)
$ErrorActionPreference = 'Stop'
$Tu = Split-Path -Parent $MyInvocation.MyCommand.Path

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;
using System.Text;

public static class Kspkg
{
    const int SPIS = 64 * 1024 * 1024, WPIS = 256, MIB = 1024 * 1024;
    const ulong KLUCZ = 0x9F9721A97D1135C1UL;

    static void Xor(byte[] b)
    {
        byte[] k = BitConverter.GetBytes(KLUCZ);
        for (int i = 0; i < b.Length; i++) b[i] ^= k[i & 7];
    }
    static byte[] Czytaj(FileStream f, long od, int ile)
    {
        byte[] b = new byte[ile]; int n = 0;
        f.Seek(od, SeekOrigin.Begin);
        while (n < ile) { int r = f.Read(b, n, ile - n); if (r <= 0) throw new Exception("Plik gry jest uciety."); n += r; }
        return b;
    }
    static byte[] Spis(FileStream f, long koniec)
    {
        if (koniec < SPIS) throw new Exception("To nie wyglada na plik content.kspkg.");
        byte[] s = Czytaj(f, koniec - SPIS, SPIS); Xor(s); return s;
    }
    static string Skrot(byte[] b)
    {
        using (SHA256 h = SHA256.Create()) return BitConverter.ToString(h.ComputeHash(b)).Replace("-", "").ToLowerInvariant();
    }
    static ulong Fnv(string p)
    {
        ulong h = 0xCBF29CE484222325UL;
        foreach (byte c in Encoding.Unicode.GetBytes(p.ToLowerInvariant())) { h ^= c; h = unchecked(h * 0x100000001B3UL); }
        return h;
    }
    static int Znajdz(byte[] spis, string sciezka)
    {
        ulong h = Fnv(sciezka);
        for (int i = 0; i < SPIS && spis[i] != 0; i += WPIS)
            if (BitConverter.ToUInt64(spis, i + 232) == h)
            {
                if (spis[i + 229] != 1) throw new Exception("Nieoczekiwany format wpisu " + sciezka);
                return i;
            }
        throw new Exception("W pliku gry nie ma " + sciezka + ". Ta wersja gry nie jest obslugiwana.");
    }
    static byte[] Tabela(FileStream f, byte[] spis, string sciezka)
    {
        int i = Znajdz(spis, sciezka);
        ulong ile = BitConverter.ToUInt64(spis, i + 240), od = BitConverter.ToUInt64(spis, i + 248);
        if (ile > 64UL * MIB || od + ile > (ulong)f.Length) throw new Exception("Bledny wpis " + sciezka);
        byte[] b = Czytaj(f, (long)od, (int)ile); Xor(b); return b;
    }

    // --- protobuf: TableData.preset (pole 2) . lines (pole 3)
    static ulong Vi(byte[] b, ref int o)
    {
        ulong r = 0; int s = 0;
        while (true)
        {
            if (o >= b.Length || s > 63) throw new Exception("Nieznany format tabeli.");
            byte c = b[o++]; r |= (ulong)(c & 127) << s; s += 7;
            if (c < 128) return r;
        }
    }
    static void Vo(List<byte> o, ulong n) { while (n > 127) { o.Add((byte)(n & 127 | 128)); n >>= 7; } o.Add((byte)n); }
    static byte[] Kawalek(byte[] b, int od, int ile) { byte[] r = new byte[ile]; Buffer.BlockCopy(b, od, r, 0, ile); return r; }

    // zwraca pola: numer, poczatek pola, poczatek tresci, koniec
    static List<int[]> Pola(byte[] b)
    {
        List<int[]> w = new List<int[]>(); int o = 0;
        while (o < b.Length)
        {
            int p = o; ulong k = Vi(b, ref o); int t = (int)(k & 7), d = o;
            if (t == 0) Vi(b, ref o);
            else if (t == 1) o += 8;
            else if (t == 5) o += 4;
            else if (t == 2) { ulong n = Vi(b, ref o); d = o; if (n > (ulong)(b.Length - o)) throw new Exception("Nieznany format tabeli."); o += (int)n; }
            else throw new Exception("Nieznany format tabeli.");
            if (o > b.Length) throw new Exception("Nieznany format tabeli.");
            w.Add(new int[] { (int)(k >> 3), p, d, o });
        }
        return w;
    }
    static List<byte[]> Wiersze(byte[] tabela)
    {
        List<byte[]> w = new List<byte[]>();
        foreach (int[] p in Pola(tabela))
            if (p[0] == 2)
            {
                byte[] s = Kawalek(tabela, p[2], p[3] - p[2]);
                foreach (int[] q in Pola(s)) if (q[0] == 3) w.Add(Kawalek(s, q[2], q[3] - q[2]));
            }
        return w;
    }
    static byte[] Dopisz(byte[] tabela, string[] nowe)
    {
        List<byte> o = new List<byte>(); int ile = 0;
        foreach (int[] p in Pola(tabela))
        {
            if (p[0] != 2) { o.AddRange(Kawalek(tabela, p[1], p[3] - p[1])); continue; }
            ile++;
            List<byte> s = new List<byte>(Kawalek(tabela, p[2], p[3] - p[2]));
            foreach (string h in nowe)
            {
                byte[] w = new byte[h.Length / 2];
                for (int i = 0; i < w.Length; i++) w[i] = Convert.ToByte(h.Substring(2 * i, 2), 16);
                s.Add(0x1A); Vo(s, (ulong)w.Length); s.AddRange(w);
            }
            o.Add(0x12); Vo(o, (ulong)s.Count); o.AddRange(s);
        }
        if (ile != 1) throw new Exception("Nieznany format tabeli.");
        byte[] r = o.ToArray();
        if (Wiersze(r).Count != Wiersze(tabela).Count + nowe.Length) throw new Exception("Kontrola tabeli nie powiodla sie.");
        return r;
    }
    static bool Zawiera(byte[] b, byte[] w)
    {
        for (int i = 0; i + w.Length <= b.Length; i++) { int j = 0; while (j < w.Length && b[i + j] == w[j]) j++; if (j == w.Length) return true; }
        return false;
    }

    public static readonly string[] TABELE = { @"system\tracks.table", @"system\track_containers.table", @"system\track_layouts.table" };

    public static FileStream Otworz(string plik, bool zapis)
    {
        return new FileStream(plik, FileMode.Open, zapis ? FileAccess.ReadWrite : FileAccess.Read, zapis ? FileShare.None : FileShare.ReadWrite);
    }
    public static string SkrotSpisu(string plik, long koniec) { using (FileStream f = Otworz(plik, false)) return Skrot(Spis(f, koniec)); }

    public static string SkrotKonca(byte[] k) { byte[] s = Kawalek(k, k.Length - SPIS, SPIS); Xor(s); return Skrot(s); }

    // czy trasa jest na liscie torow
    public static bool NaLiscie(string plik, string id)
    {
        using (FileStream f = Otworz(plik, false))
        {
            byte[] t = Tabela(f, Spis(f, f.Length), TABELE[0]);
            byte[] w = Encoding.UTF8.GetBytes("content\\tracks\\" + id + "\\");
            foreach (byte[] x in Wiersze(t)) if (Zawiera(x, w)) return true;
            return false;
        }
    }
    // koniec, ktory trzeba dopisac: 3 tabele, wyrownanie do 1 MiB, nowy spis
    public static byte[] Koniec(string plik, string[][] nowe)
    {
        using (FileStream f = Otworz(plik, false))
        {
            long start = f.Length; byte[] spis = Spis(f, start); MemoryStream m = new MemoryStream();
            for (int t = 0; t < 3; t++)
            {
                byte[] b = Dopisz(Tabela(f, spis, TABELE[t]), nowe[t]); int i = Znajdz(spis, TABELE[t]);
                Buffer.BlockCopy(BitConverter.GetBytes((ulong)b.Length), 0, spis, i + 240, 8);
                Buffer.BlockCopy(BitConverter.GetBytes((ulong)(start + m.Length)), 0, spis, i + 248, 8);
                Xor(b); m.Write(b, 0, b.Length);
            }
            int wyr = (int)((MIB - (start + m.Length) % MIB) % MIB); m.Write(new byte[wyr], 0, wyr);
            Xor(spis); m.Write(spis, 0, spis.Length); return m.ToArray();
        }
    }
    public static void Dolacz(string plik, long start, byte[] koniec)
    {
        using (FileStream f = Otworz(plik, true))
        {
            if (f.Length != start) throw new Exception("Plik gry zmienil sie w trakcie.");
            try { f.Seek(start, SeekOrigin.Begin); f.Write(koniec, 0, koniec.Length); f.Flush(true); }
            catch { f.SetLength(start); throw; }
        }
    }
    public static void Utnij(string plik, long rozmiar) { using (FileStream f = Otworz(plik, true)) { f.SetLength(rozmiar); f.Flush(true); } }
}
'@

function Znajdz-Gre {
    if ($Gra) { return $Gra }
    $steam = @()
    foreach ($k in 'HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam') {
        $w = Get-ItemProperty $k -ErrorAction SilentlyContinue
        if ($w.SteamPath) { $steam += $w.SteamPath }; if ($w.InstallPath) { $steam += $w.InstallPath }
    }
    $bib = @($steam)
    foreach ($s in $steam) {
        $v = Join-Path $s 'steamapps\libraryfolders.vdf'
        if (Test-Path -LiteralPath $v) { foreach ($m in [regex]::Matches((Get-Content -LiteralPath $v -Raw -Encoding UTF8), '"path"\s+"([^"]+)"')) { $bib += $m.Groups[1].Value.Replace('\\', '\') } }
    }
    foreach ($b in $bib) {
        $g = Join-Path $b 'steamapps\common\Assetto Corsa EVO'
        if (Test-Path -LiteralPath (Join-Path $g 'content.kspkg')) { return $g }
    }
    $g = (Read-Host 'Nie znalazlem gry. Wklej sciezke folderu "Assetto Corsa EVO"').Trim('" ')
    if ($g -and (Test-Path -LiteralPath (Join-Path $g 'content.kspkg'))) { return $g }
    throw 'W tym folderze nie ma pliku content.kspkg.'
}
function Folder-Modow {
    if ($Mody) { return $Mody }
    $s = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders' -ErrorAction SilentlyContinue).'{4C5C32FF-BB9D-43B0-B5B4-2D72E54EAAA4}'
    if ($s) { $s = [Environment]::ExpandEnvironmentVariables($s) } else { $s = Join-Path $env:USERPROFILE 'Saved Games' }
    Join-Path $s 'ACE\mods'
}
function Sprawdz-CzyGraDziala { if (Get-Process -Name 'AssettoCorsaEVO*' -ErrorAction SilentlyContinue) { throw 'Assetto Corsa EVO jest uruchomione. Zamknij gre i sprobuj jeszcze raz.' } }

# Cofa wpis na liscie torow. Zwraca opis tego, co zrobila.
function Cofnij-Liste([string]$pkg, [string]$nota) {
    if (-not (Test-Path -LiteralPath $nota)) { return 'brak zapisanej zmiany w pliku gry' }
    $st = Get-Content -LiteralPath $nota -Raw | ConvertFrom-Json
    $jest = (Get-Item -LiteralPath $pkg).Length; $przed = [long]$st.rozmiar_przed; $po = [long]$st.rozmiar_po
    if ($jest -eq $przed -and [Kspkg]::SkrotSpisu($pkg, $jest) -eq $st.spis_przed) { Remove-Item -LiteralPath $nota; return 'plik gry byl juz bez zmian' }
    $nasz = $false
    if ($jest -gt $przed -and $jest -le $po -and [Kspkg]::SkrotSpisu($pkg, $przed) -eq $st.spis_przed) {
        # pelny dopisek musi miec nasz spis; krotszy to zapis przerwany w polowie
        $nasz = ($jest -lt $po) -or ([Kspkg]::SkrotSpisu($pkg, $jest) -eq $st.spis_po)
    }
    if ($nasz) { [Kspkg]::Utnij($pkg, $przed); Remove-Item -LiteralPath $nota; return 'plik gry przywrocony' }
    return $null
}

# Lista plikow wgranych przez ten instalator (osobna zmienna: PowerShell 5.1 podaje tablice jako jeden obiekt).
function Nasze-Pliki([string]$spis) {
    if (-not (Test-Path -LiteralPath $spis)) { return }
    $l = Get-Content -LiteralPath $spis -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($p in $l) { $p }
}
# Przenosi pliki z zachowaniem podfolderow. Istniejacego pliku nigdy nie nadpisuje. Zwraca liczbe przeniesionych.
function Przenies([string]$z, [string]$do, [string[]]$wzgledne) {
    $n = 0
    foreach ($w in $wzgledne) {
        $a = Join-Path $z $w; $b = Join-Path $do $w
        if (-not (Test-Path -LiteralPath $a)) { continue }
        if (Test-Path -LiteralPath $b) { throw "Nie przenosze $a, bo istnieje juz $b. Przenies jeden z nich w inne miejsce i sprobuj jeszcze raz." }
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $b) | Out-Null
        Move-Item -LiteralPath $a -Destination $b; $n++
    }
    $n
}
function Pliki-W([string]$folder) {
    if (-not (Test-Path -LiteralPath $folder)) { return }
    $f = (Resolve-Path -LiteralPath $folder).Path.TrimEnd('\', '/')
    foreach ($p in Get-ChildItem -LiteralPath $f -Recurse -File) { $p.FullName.Substring($f.Length + 1) }
}

function Uruchom {
    $tor = Get-Content -LiteralPath (Join-Path $Tu 'tor.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $g = Znajdz-Gre; $pkg = Join-Path $g 'content.kspkg'; $m = Folder-Modow
    if (-not $Stan) { $script:Stan = Join-Path $env:LOCALAPPDATA 'GdyniaMod' }
    $nota = Join-Path $Stan 'lista_torow.json'; $spisPlikow = Join-Path $Stan ('pliki_' + $tor.id + '.json')
    $kopia = $m.TrimEnd('\', '/') + '_kopia_gdynia'; $src = Join-Path $Tu 'mods'; $nowe = @(Pliki-W $src); $stare = @(Nasze-Pliki $spisPlikow)
    $cudze = @($nowe | Where-Object { ($stare -notcontains $_) -and (Test-Path -LiteralPath (Join-Path $m $_)) })
    Write-Host "Gra:   $g"; Write-Host "Mody:  $m"; Write-Host "Mod:   $($tor.nazwa) $($tor.wersja)"; Write-Host ''

    if ($Co -eq 'sprawdz') {
        Write-Host ('Na liscie torow: ' + $(if ([Kspkg]::NaLiscie($pkg, $tor.id)) { 'tak' } else { 'nie' }))
        Write-Host ('Pliki moda:      ' + $(if (Test-Path -LiteralPath $spisPlikow) { 'zainstalowane' } elseif ($cudze) { 'sa, ale nie z tego instalatora' } else { 'brak' }))
        if (Test-Path -LiteralPath $kopia) { Write-Host "Kopia wczesniejszych plikow: $kopia" }
        Write-Host ('Zmiana do cofniecia: ' + $(if (Test-Path -LiteralPath $nota) { 'tak' } else { 'nie' })); return
    }
    Sprawdz-CzyGraDziala
    New-Item -ItemType Directory -Force -Path $Stan | Out-Null

    if ($Co -eq 'odinstaluj') {
        $r = Cofnij-Liste $pkg $nota
        if ($null -eq $r) {
            Write-Host 'Plik gry zmienil sie od instalacji (aktualizacja albo inny mod), wiec go nie ruszam.' -ForegroundColor Yellow
            if ([Kspkg]::NaLiscie($pkg, $tor.id)) { Write-Host 'Trasa jest nadal na liscie. W Steam: gra > Wlasciwosci > Zainstalowane pliki > Sprawdz spojnosc plikow gry, potem uruchom ODINSTALUJ jeszcze raz.' -ForegroundColor Yellow; exit 2 }
            Remove-Item -LiteralPath $nota
        } else { Write-Host "Lista torow: $r." }
        foreach ($p in $stare) { $c = Join-Path $m $p; if (Test-Path -LiteralPath $c) { Remove-Item -LiteralPath $c } }
        if (Test-Path -LiteralPath $spisPlikow) { Remove-Item -LiteralPath $spisPlikow }
        if (Test-Path -LiteralPath $kopia) {
            $n = Przenies $kopia $m @(Pliki-W $kopia); Remove-Item -LiteralPath $kopia -Recurse
            Write-Host "Przywrocone wczesniejsze pliki: $n."
        }
        if ([Kspkg]::NaLiscie($pkg, $tor.id)) { Write-Host 'Trasa zostaje na liscie torow, bo dopisal ja inny program.' -ForegroundColor Yellow }
        Write-Host 'Gotowe, mod jest odinstalowany.' -ForegroundColor Green; return
    }

    # --- instalacja
    if (-not $nowe) { throw 'Brak folderu "mods" obok instalatora. Rozpakuj cala paczke, nie uruchamiaj jej ze srodka archiwum.' }
    $r = Cofnij-Liste $pkg $nota    # nowa wersja: najpierw zdejmujemy stary wpis
    if ($null -eq $r) { if ([Kspkg]::NaLiscie($pkg, $tor.id)) { Write-Host 'Po instalacji inny program zmienil plik gry; trasa jest juz na liscie, wiec lista zostaje bez zmian.' -ForegroundColor Yellow } else { Remove-Item -LiteralPath $nota } }
    if ($cudze) {
        $n = Przenies $m $kopia $cudze
        Write-Host "W folderze modow byly juz pliki o tych nazwach ($n). Przenioslem je do $kopia, wroca przy odinstalowaniu." -ForegroundColor Yellow
    }
    # Spis powstaje przed kopiowaniem, zeby odinstalowanie usunelo tez pliki z przerwanej instalacji.
    ConvertTo-Json -InputObject @(@($stare) + $nowe | Select-Object -Unique) | Set-Content -LiteralPath $spisPlikow -Encoding UTF8
    Write-Host "Kopiuje pliki ($([math]::Round((Get-ChildItem -LiteralPath $src -Recurse -File | Measure-Object Length -Sum).Sum / 1MB)) MB)..."
    foreach ($w in $nowe) {
        $c = Join-Path $m $w; New-Item -ItemType Directory -Force -Path (Split-Path -Parent $c) | Out-Null
        Copy-Item -LiteralPath (Join-Path $src $w) -Destination $c -Force
    }
    foreach ($w in $stare) { $c = Join-Path $m $w; if (($nowe -notcontains $w) -and (Test-Path -LiteralPath $c)) { Remove-Item -LiteralPath $c } }   # pliki starszej wersji
    ConvertTo-Json -InputObject @($nowe) | Set-Content -LiteralPath $spisPlikow -Encoding UTF8
    if (Test-Path -LiteralPath (Join-Path $m 'ac2evo_tracks_registry.kspkg')) { Write-Host 'Uwaga: w folderze modow jest ac2evo_tracks_registry.kspkg z konwertera ac2evo. Moze ukrywac te trase na liscie.' -ForegroundColor Yellow }

    if ([Kspkg]::NaLiscie($pkg, $tor.id)) { Write-Host 'Trasa jest juz na liscie torow.' }
    else {
        $przed = (Get-Item -LiteralPath $pkg).Length
        $wiersze = New-Object 'string[][]' 3
        $wiersze[0] = [string[]]@($tor.wiersze.tracks); $wiersze[1] = [string[]]@($tor.wiersze.track_containers); $wiersze[2] = [string[]]@($tor.wiersze.track_layouts)
        $k = [Kspkg]::Koniec($pkg, $wiersze)
        # Notatka powstaje przed zapisem, zeby dalo sie cofnac takze przerwany zapis.
        $st = @{ plik = $pkg; rozmiar_przed = $przed; rozmiar_po = $przed + $k.Length; spis_przed = [Kspkg]::SkrotSpisu($pkg, $przed); spis_po = [Kspkg]::SkrotKonca($k) }
        $st | ConvertTo-Json | Set-Content -LiteralPath $nota -Encoding UTF8
        try { [Kspkg]::Dolacz($pkg, $przed, $k); if (-not [Kspkg]::NaLiscie($pkg, $tor.id)) { throw 'Kontrola po zapisie nie powiodla sie.' } }
        catch { $b = $_; if ((Get-Item -LiteralPath $pkg).Length -gt $przed) { [Kspkg]::Utnij($pkg, $przed) }; Remove-Item -LiteralPath $nota; throw $b }
        Write-Host 'Trasa dopisana do listy torow.'
    }
    Write-Host "Gotowe. W grze wybierz trase ""$($tor.nazwa)""." -ForegroundColor Green
    Write-Host 'Zanim zagrasz online albo gdy gra dostanie aktualizacje, przeczytaj CZYTAJ-MNIE.txt.'
}

try { Uruchom }
catch [UnauthorizedAccessException] { Write-Host 'Windows nie pozwala zmienic pliku gry. Kliknij plik .cmd prawym przyciskiem i wybierz "Uruchom jako administrator".' -ForegroundColor Red; exit 1 }
catch { Write-Host ('Blad: ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }
