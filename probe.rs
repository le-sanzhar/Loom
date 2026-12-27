
#[cfg(test)]
mod viewer_probe {
    use super::*;
    use crate::desktop::{panes, window as windows, wm};
    use std::cell::RefCell;

    // The photo viewer is a window without a border too: it opens as a window and is then turned to the whole screen
    #[test]
    fn a_viewer_goes_to_the_whole_screen_and_back() {
        type Look = (&'static str, bool, bool, bool, (i32, i32, i32, i32));
        thread_local! { static SEEN: RefCell<Vec<Look>> = const { RefCell::new(Vec::new()) }; }
        fn look(cx: &mut App, when: &'static str, turns: bool) {
            panes::each_open(cx, |id, window| {
                if id != 53 {
                    return;
                }
                let system = system_window(window).unwrap();
                let (style, frame) = (system.style(), system.GetWindowRect().unwrap());
                SEEN.with_borrow_mut(|seen| seen.push((when, window.is_fullscreen(), style.has(co::WS::MAXIMIZEBOX), style.has(co::WS::SIZEBOX), (frame.left, frame.top, frame.right, frame.bottom))));
                if turns {
                    window.toggle_fullscreen();
                }
            });
        }
        gpui_platform::application().run(|cx| {
            cx.spawn(async move |cx| {
                wm::loom_host_bare_window(53);
                panes::loom_host_open_window(53, c"Viewer".try_into().unwrap(), 400., 300.);
                cx.update(windows::open_asked);
                for (when, turns) in [("opened", true), ("whole screen", true), ("back", true), ("whole screen again", true), ("back again", false)] {
                    cx.background_executor().timer(Duration::from_millis(1200)).await;
                    cx.update(|cx| look(cx, when, turns));
                }
                cx.update(|cx| cx.quit());
            })
            .detach();
        });
        let seen = SEEN.take();
        for one in &seen {
            println!("VIEWER {}: full screen {}, maximize box {}, sizing border {}, {:?}", one.0, one.1, one.2, one.3, one.4);
        }
        assert_eq!(seen.iter().map(|one| one.1).collect::<Vec<_>>(), [false, true, false, true, false]);
        assert_eq!((seen[0].4, seen[1].4, seen[1].4.0, seen[1].4.1), (seen[2].4, seen[3].4, 0, 0));
        assert_eq!(seen[0].4, seen[4].4);
    }
}
