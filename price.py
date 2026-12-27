import sys
rows = {tuple(l.split()[1:4]): int(l.split()[4]) for l in open(sys.argv[1]) if l.startswith('PRICE')}
for way, name in (('way=0', 'painted'), ('way=1', 'kept')):
    per = [(rows[s, way, 'frames=1500'] - rows[s, way, 'frames=500']) / 1000 for s in ('base', 'change')]
    print(f"TABLE {name}: {per[0]:.0f} -> {per[1]:.0f} instructions in a frame, {100 * (per[1] / per[0] - 1):+.2f} %")
