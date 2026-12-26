"""Wiersze trasy dla trzech tabel listy torow AC EVO, bez schematow i plikow gry. Uklad pol jak przy oryginalnych torach gry."""
import struct


def vi(n):
    o = b''
    while n > 127: o += bytes([n & 127 | 128]); n >>= 7
    return o + bytes([n])


def num(f, n): return vi(f << 3) + vi(n)
def txt(f, b): b = b.encode() if isinstance(b, str) else b; return vi(f << 3 | 2) + vi(len(b)) + b
def f32(f, x): return vi(f << 3 | 5) + struct.pack('<f', x)
def f64(f, x): return vi(f << 3 | 1) + struct.pack('<d', x)


def wiersze(tid, nazwa, backend, dlugosc, ramka, miejsca=8, freeroam=False, uklad='Main'):
    """-> {'tracks': [hex], 'track_containers': [hex...], 'track_layouts': [hex]}; ramka: (min x, min z, bok) mapki w metrach"""
    root = f'content\\tracks\\{tid}'; sc = lambda x: txt(11, f'{root}\\containers\\{x}.scene')
    tor = txt(2, txt(1, nazwa) + txt(3, root) + txt(4, f'{root}\\{tid}.scene') + txt(5, 'POL') + txt(6, f64(1, 18.55) + f64(2, 54.51)) + txt(8, f'{root}\\{tid}.track') + num(10, 1) + txt(13, 'Europe'))
    obraz = txt(18, f32(2, ramka[0]) + f32(3, ramka[1]) + f32(4, ramka[2])); K = []
    for tryb, pole, n, czesci in (('Race', 5, miejsca, ('timelines_main', 'spawnpoints_grid', 'spawnpoints_pitlane')), ('Time Attack', 6, miejsca, ('timelines_main', 'spawnpoints_pitlane')),
                                  ('Hotstint', 7, 1, ('timelines_main', 'spawnpoints_hotlap', 'spawnpoints_pitlane')), ('Hotlap', 23, 1, ('timelines_main', 'spawnpoints_hotlap', 'spawnpoints_pitlane'))):
        fl = num(pole, 1); K.append(txt(8, txt(1, f'{uklad} {tryb}') + (fl if pole < 8 else b'') + num(8, dlugosc) + num(9, n) + txt(10, nazwa) + b''.join(map(sc, czesci)) + txt(14, uklad) + num(16, 1) + num(17, 10) + obraz + num(21, backend) + (fl if pole > 8 else b'')))
    K.append(txt(8, txt(1, 'No Game Mode') + num(8, dlugosc) + txt(10, nazwa) + sc('layout_main') + txt(14, uklad) + num(15, 1) + num(17, 10) + txt(18, b'') + num(20, 1) + num(21, backend)))
    if freeroam: K.append(txt(8, txt(1, 'Freeroam') + num(3, 1) + num(9, miejsca) + txt(10, nazwa) + b''.join(map(sc, ('layout_main', 'spawnpoints_pitlane', 'spawnpoints_grid'))) + txt(14, 'Freeroam') + num(16, 1) + num(17, 1)))
    ukl = txt(31, txt(1, nazwa) + txt(2, uklad) + num(10, 1))
    return dict(tracks=[tor.hex()], track_containers=[k.hex() for k in K], track_layouts=[ukl.hex()])
