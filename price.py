import sys
rows = {tuple(l.split()[1:4]): int(l.split()[4]) for l in open(sys.argv[1]) if l.startswith('PRICE')}
names = ['painted', 'kept', 'none on the screen', '2 pictures in 30 colors', 'blurred', 'background', 'one picture 60 times', '15 pictures in 4 colors']
worst = {}
for side in dict.fromkeys(k[0] for k in rows if k[0] != 'base'):
    for way, name in enumerate(names):
        per = [(rows[s, f'way={way}', 'frames=1500'] - rows[s, f'way={way}', 'frames=500']) / 1000 for s in ('base', side)]
        more = 100 * (per[1] / per[0] - 1); worst[side] = max(worst.get(side, -100), more)
        print(f"TABLE {side}, {name}: {per[0]:.0f} -> {per[1]:.0f} instructions in a frame, {more:+.2f} %{'  DEARER' if more > 0.3 else ''}")
sys.exit(worst['change'] > 0.3)
