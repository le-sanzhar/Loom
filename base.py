import re, sys
W, B = (root + '/Devkit/gpui/src/desktop/' for root in sys.argv[1:3])
def read(root, name): return open(root + name).read()
def put(name, text): open(B + name, 'w').write(text)
def cut(text, start, end): i = text.index(start); return text[i:text.index(end, i) + len(end)]
def swap(text, old, new): assert text.count(old) == 1, (text.count(old), old); return text.replace(old, new)
put('panes.rs', read(W, 'panes.rs'))
new, old = read(W, 'media.rs'), read(B, 'media.rs')
line = r'#\[cfg\(test\)\]\npub use \{.*\n'
old = swap(old, re.search(line, old)[0], re.search(line, new)[0])
old = swap(old, '    pub fn is_reading(id', cut(new, '    pub fn prepared(id', '\n    }\n\n') + cut(new, '    pub fn blurred(id', '\n    }\n\n') + '    pub fn is_reading(id')
put('media.rs', old)
ids = cut(read(W, 'media/soft.rs'), '    #[cfg(test)]\n    pub(super) fn ids', '\n    }\n')
put('media/soft.rs', swap(read(B, 'media/soft.rs'), '\nimpl Media {', '\nimpl Soft {\n' + ids + '}\n\nimpl Media {'))
name = cut(read(W, 'media/pattern.rs'), '#[cfg(test)]\npub fn texture_id', '\n}\n\n')
put('media/pattern.rs', swap(read(B, 'media/pattern.rs'), '#[ffi_export]\npub fn loom_pattern_paint', name + '#[ffi_export]\npub fn loom_pattern_paint'))
