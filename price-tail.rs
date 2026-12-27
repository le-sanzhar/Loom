
#[cfg(test)]
mod price {
    use super::*;

    #[test]
    fn price_of_one_window() {
        let _guard = tests::exclusive();
        reset();
        let read = |name: &str| std::env::var(name).ok().and_then(|value| value.parse::<u32>().ok()).unwrap_or(0);
        let (frames, way) = (read("PRICE_FRAMES"), read("PRICE_WAY"));
        let ids: Vec<u32> = (0..400u32).map(|i| still::loom_image_from((&[i as u8, 1, 2, 255][..]).into(), 1)).collect();
        let paint = |id: u32, tint: u32| assert!(loom_image_paint(id, 0., 0., 0., 20., 20., 0., 0., 20., 20., 0., 0., 0., 0., tint, 1., 1.));
        for frame in 0..frames {
            STORE.with_borrow_mut(|s| {
                retire_idle(s);
                s.retired.clear();
            });
            stage::begin(rect(0., 0., 900., 700.), 2.);
            for (at, &id) in ids[..60].iter().enumerate() {
                match way {
                    1 if frame > 0 => assert_ne!(loom_image_keep(id, 0xff), 0),
                    2 if frame > 0 => {}
                    3 => paint(ids[at / 30], (at as u32 % 30) << 8 | 0xff),
                    4 => assert!(soft::loom_image_blur(id, 0., 0., 0., 20., 20., 0., 0., 20., 20., 0., 0., 20., 20., 0., 0., 0., 0., 5., 0, 1.)),
                    5 => {
                        pattern::loom_pattern_paint(id, 1, false, 0., 0., 20., 20., 0., 0., 4., 4., 1, 0., 0., 0., 0., 1.);
                    }
                    6 => paint(ids[0], 0xff),
                    7 => paint(ids[at / 4], (at as u32 % 4) << 8 | 0xff),
                    _ => paint(id, 0xff),
                }
            }
            stage::end();
        }
        reset();
        stage::reset();
    }
}
