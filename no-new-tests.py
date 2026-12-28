import re, sys
new, old = (open(root + '/Devkit/gpui/src/desktop/panes.rs').read() for root in sys.argv[1:3])
test = re.compile(r'#\[test\]\n(\s*fn (\w+)\()')
before = {m[2] for m in test.finditer(old)}
off = [m[2] for m in test.finditer(new) if m[2] not in before]
assert len(off) == 10, off
text = test.sub(lambda m: m[0] if m[2] in before else '#[allow(dead_code)]\n' + m[1], new)
open(sys.argv[1] + '/Devkit/gpui/src/desktop/panes.rs', 'w').write(text)
print('without', *off)
