use gpui::Window;

#[cfg(target_os = "linux")]
mod x11;

#[cfg(target_os = "linux")]
pub fn keep(window: &Window, on_top: bool) {
    use raw_window_handle::{HasWindowHandle, RawWindowHandle};
    let id = match HasWindowHandle::window_handle(window).map(|handle| handle.as_raw()) {
        Ok(RawWindowHandle::Xcb(handle)) => handle.window.get(),
        _ => return,
    };
    if let Err(error) = x11::keep(id, on_top) {
        eprintln!("loom: a window can't stay on top: {error}");
    }
}

#[cfg(target_os = "windows")]
pub fn keep(window: &Window, on_top: bool) {
    use raw_window_handle::{HasWindowHandle, RawWindowHandle};
    use winsafe::{HwndPlace, POINT, SIZE, co};
    let Ok(RawWindowHandle::Win32(handle)) = HasWindowHandle::window_handle(window).map(|handle| handle.as_raw()) else { return };
    let place = HwndPlace::Place(if on_top { co::HWND_PLACE::TOPMOST } else { co::HWND_PLACE::NOTOPMOST });
    if let Some(window) = super::processes::find(handle.hwnd.get() as u64) {
        let _ = window.SetWindowPos(place, POINT::default(), SIZE::default(), co::SWP::NOMOVE | co::SWP::NOSIZE | co::SWP::NOACTIVATE);
    }
}

#[cfg(not(any(target_os = "linux", target_os = "windows")))]
pub fn keep(_: &Window, _: bool) {}
