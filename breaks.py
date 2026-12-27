import subprocess,sys,re,os
R=sys.argv[1]; flags=sys.argv[2:]
D='src/desktop/'
B=[
('only the drawing window counts','panes.rs','self.0 &= !here;','self.0 = 0;'),
('a closed window still counts','panes.rs','            self.forget_closed();\n',''),
('the drawing window is never forgotten','panes.rs','self.0 &= !here;',''),
('a painted picture is not noted','media.rs','        media.painted.show();\n        media.idle = 0;\n        let tint = seen(tint);','        media.idle = 0;\n        let tint = seen(tint);'),
('colors of a window are not swept','media.rs','media.used.retain_mut(|(_, used)| used.sweep());',''),
('every color goes with a sweep','media.rs','media.used.retain_mut(|(_, used)| used.sweep());','media.used.clear();'),
('a painted color is not noted','media.rs','        media.uses(tint);\n        if let Some(image)','        if let Some(image)'),
('a kept color is not noted','media.rs','        media.uses(tint);\n        media.stamp.max(1)','        media.stamp.max(1)'),
('a kept picture is not noted','media.rs','        media.painted.show();\n        media.idle = 0;\n        media.uses(tint);\n        media.stamp.max(1)','        media.idle = 0;\n        media.uses(tint);\n        media.stamp.max(1)'),
('the size settles for any window','media.rs','if media.painted.is_here() {','{'),
('the background is swept by any window','media/pattern.rs','!texture.painted.sweep()','!(texture.painted.is_here() && texture.painted.sweep())'),
('the background is never swept','media/pattern.rs','!texture.painted.sweep()','false'),
('a blur is swept by any window','media/soft.rs','known.used.sweep()','known.used.is_here() && known.used.sweep()'),
('a blur is never swept','media/soft.rs','known.used.sweep()','true'),
('a reused blur is not noted','media/soft.rs','            known.used.show();\n            return','            return'),
('a photo of two windows never shrinks','media.rs','is_shown_smaller\n    }','is_shown_smaller && !(super::panes::is_open(0) && super::panes::is_open(1))\n    }'),
('a photo shrinks while it is shown','media.rs','self.whole && self.idle > 0 &&','self.whole &&'),
('there is no limit of copies','media.rs','media.prepared.len() >= crate::budget::PREPARED_COPY_CAP','false'),
('copies stay when no window shows the picture','media.rs','PREPARED_IDLE_SWEEPS && !media.prepared.is_empty() {','PREPARED_IDLE_SWEEPS && false {'),
('copies that a shown picture no longer needs stay','media.rs','            if !media.prepared.is_empty() {','            if false {'),
('a closed picture keeps its blur','media.rs','        retired.extend(self.soft.drain(..).flat_map(Soft::into_images));\n','        self.soft.clear();\n'),
]
os.chdir(R+'/Devkit/gpui'); missed=0
for name,f,a,b in B:
    p=D+f; s=open(p).read(); assert s.count(a)==1,(name,s.count(a))
    open(p,'w').write(s.replace(a,b))
    r=subprocess.run(['cargo','test','--locked','--lib','--features','capture',*flags,'--','desktop::panes','desktop::media'],capture_output=True,text=True,errors='replace')
    open(p,'w').write(s)
    out=r.stdout+r.stderr
    if not re.search(r'^test result',out,re.M): print('DID NOT BUILD',name,re.findall(r'^error.*',out,re.M)[:3]); missed+=1; continue
    bad=[x.split('::',1)[1] for x in re.findall(r'^test (\S+) \.\.\. FAILED',out,re.M)]
    print('NOTICED' if bad else 'NOT NOTICED',name,len(bad),' '.join(b.split('::')[-1] for b in bad[:4]),flush=True); missed+=not bad
print('missed',missed); sys.exit(bool(missed))
