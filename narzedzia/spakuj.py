"""Sklada paczke do wydania i sprawdza, czy nie ma w niej niczego, co nie powinno byc publiczne.

  python spakuj.py <trojmiasto_gdynia.kspkg> <trojmiasto_gdynia.trackmod.json> <wersja> <min x> <min z> <bok> [folder wyjsciowy]

min x, min z, bok: ramka mapki w metrach (TRASA w gdynia_lista_torow.py). Wynik: Gdynia-<wersja>.zip i suma SHA-256. Wymaga numpy.
"""
import hashlib, json, re, struct, sys, zipfile
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import tor  # noqa: E402

SPIS, WPIS, KLUCZ = 64 * 1024 * 1024, 256, np.uint64(0x9F9721A97D1135C1)
NAZWA, NUMER = 'Trojmiasto Gdynia', 5000
PRYWATNE = re.compile(rb'(?i)[a-z]:[\\/]+(users|program files)|[\\/]home[\\/]\w+[\\/]|dropbox|@gmail|appdata')
LIMIT = 2 * 1024 ** 3   # GitHub: plik wydania musi byc mniejszy niz 2 GiB


def xor(b): n = len(b); return (np.frombuffer(b + bytes(-n % 8), np.uint64) ^ KLUCZ).tobytes()[:n]


def sprawdz(kspkg, tid):
    bledy, tekstury = [], []
    with open(kspkg, 'rb') as f:
        f.seek(-SPIS, 2); s = xor(f.read(SPIS)); n = 0
        for i in range(0, SPIS, WPIS):
            if not s[i]: break
            kat, szyfr, dl = struct.unpack_from('<BBH', s, i + 228); p = s[i:i + dl].decode(); _, ile, od = struct.unpack_from('<QQQ', s, i + 232)
            if kat: continue
            n += 1
            if not (p.startswith(f'content\\tracks\\{tid}\\') or re.fullmatch(rf'uiresources\\images\\\w+\\{tid}-[\w-]+\.\w+', p)): bledy.append(f'plik spoza trasy: {p}')
            if p.endswith('.texturemips'): tekstury.append(p); continue   # same piksele
            f.seek(od); b = f.read(ile); m = PRYWATNE.search(xor(b) if szyfr else b)
            if m: bledy.append(f'prywatny tekst w {p}: {m.group()[:60]}')
    print(f'plikow w trasie: {n}, w tym tekstur: {len(tekstury)}')
    if bledy or not n: sys.exit('\n'.join(bledy[:20]) or 'pusty spis')


def main():
    if len(sys.argv) < 7: sys.exit(__doc__)
    kspkg, meta, wersja = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]; ramka = tuple(map(float, sys.argv[4:7])); out = Path(sys.argv[7] if len(sys.argv) > 7 else 'wydanie'); out.mkdir(parents=True, exist_ok=True)
    m = json.loads(meta.read_text('utf-8')); tid = m['track_id']; assert kspkg.stem == tid, 'nazwa pliku musi byc taka jak track_id'
    m['display_name'] = NAZWA; sprawdz(kspkg, tid); repo = Path(__file__).resolve().parent.parent
    opis = dict(id=tid, nazwa=NAZWA, wersja=wersja, wiersze=tor.wiersze(tid, NAZWA, NUMER, int(m['length_m']), ramka)); g = f'Gdynia-{wersja}'; z = out / f'{g}.zip'
    with zipfile.ZipFile(z, 'w', zipfile.ZIP_DEFLATED, compresslevel=6, allowZip64=True) as a:
        for p in sorted((repo / 'instalator').iterdir()): a.write(p, f'{g}/{p.name}')
        for p in ('ZRODLA.md', 'ZMIANY.md', 'LICENSE', 'LICENCJA-ez-tree.txt'): a.write(repo / p, f'{g}/{p}')
        a.writestr(f'{g}/tor.json', json.dumps(opis, indent=1)); a.writestr(f'{g}/mods/{meta.name}', json.dumps(m, indent=1)); a.write(kspkg, f'{g}/mods/{kspkg.name}')
    r = z.stat().st_size
    if r >= LIMIT: sys.exit(f'{z.name} ma {r} B, a GitHub przyjmuje pliki mniejsze niz 2 GiB. Zmniejsz tekstury albo podziel paczke.')
    with open(z, 'rb') as f: h = hashlib.file_digest(f, 'sha256').hexdigest()
    (out / f'{g}.sha256').write_text(f'{h}  {z.name}\n'); print(f'{z}: {r / 1e6:.0f} MB, sha256 {h}')


if __name__ == '__main__': main()
