import sys
p = sys.argv[1] + '/Devkit/gpui/src/desktop/media.rs'; s = open(p).read()
old = """            store.retired.extend(
                media
                    .prepared
                    .extract_if(|key, _| !media.used.contains(key))
                    .map(|(_, image)| image),
            );
"""
idle = "            if media.idle >= crate::budget::PREPARED_IDLE_SWEEPS {"
assert s.count(old) == 1 and s.count(idle) == 1
s = s.replace(old, "            if !media.prepared.is_empty() {\n" + old + "            }\n").replace(idle, idle[:-1] + "&& !media.prepared.is_empty() {")
open(p, 'w').write(s)
