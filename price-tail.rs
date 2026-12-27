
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
        for frame in 0..frames {
            STORE.with_borrow_mut(|s| {
                retire_idle(s);
                s.retired.clear();
            });
            stage::begin(rect(0., 0., 900., 700.), 2.);
            for &id in &ids[..60] {
                if way == 1 && frame > 0 {
                    assert_ne!(loom_image_keep(id, 0xff), 0);
                } else {
                    assert!(loom_image_paint(id, 0., 0., 0., 20., 20., 0., 0., 20., 20., 0., 0., 0., 0., 0xff, 1., 1.));
                }
            }
            stage::end();
        }
        reset();
        stage::reset();
    }
}
