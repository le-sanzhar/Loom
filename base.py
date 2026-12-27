import re,sys
W=sys.argv[1]+'/Devkit/gpui/src/desktop/'; B=sys.argv[2]+'/Devkit/gpui/src/desktop/'
s=open(W+'panes.rs').read(); open(B+'panes.rs','w').write(s)
m=open(B+'media.rs').read()
m=m.replace("pixels::{loom_pixels_paint, with_enlarged}, still","pixels::{loom_pixels_paint, with_enlarged}, soft::loom_image_blur, still",1)
m=m.replace("    pub fn is_reading(id","""    pub fn blurred(id: u32) -> Vec<ImageId> {
        STORE.with_borrow(|s| s.items[id as usize - 1].soft.iter().flat_map(Soft::ids).collect())
    }

    pub fn is_reading(id""",1); open(B+'media.rs','w').write(m)
t=open(B+'media/soft.rs').read()
t=t.replace("impl Media {","""impl Soft {
    #[cfg(test)]
    pub(super) fn ids(&self) -> impl Iterator<Item = gpui::ImageId> {
        self.images.iter().map(|known| known.image.id)
    }
}

impl Media {""",1); open(B+'media/soft.rs','w').write(t)
