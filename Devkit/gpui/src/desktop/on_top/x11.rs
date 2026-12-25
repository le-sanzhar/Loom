use x11rb::{
    connection::Connection as _,
    errors::ReplyOrIdError,
    protocol::xproto::{AtomEnum, ClientMessageEvent, ConnectionExt as _, EventMask, MapState, PropMode, Window},
    rust_connection::RustConnection,
    wrapper::ConnectionExt as _,
};

x11rb::atom_manager! {
    Atoms: AtomsCookie {
        _NET_WM_STATE,
        _NET_WM_STATE_ABOVE,
    }
}

const FROM_THE_APP: u32 = 1;

pub fn keep(window: Window, on_top: bool) -> Result<(), Box<dyn std::error::Error>> {
    let (connection, _) = RustConnection::connect(None)?;
    Ok(change(&connection, window, on_top)?)
}

fn change(connection: &RustConnection, window: Window, on_top: bool) -> Result<(), ReplyOrIdError> {
    let atoms = Atoms::new(connection)?.reply()?;
    let root = connection.get_geometry(window)?.reply()?.root;
    if connection.get_window_attributes(window)?.reply()?.map_state == MapState::UNMAPPED {
        let mut states = states(connection, &atoms, window)?;
        states.retain(|state| *state != atoms._NET_WM_STATE_ABOVE);
        states.extend(on_top.then_some(atoms._NET_WM_STATE_ABOVE));
        return Ok(connection.change_property32(PropMode::REPLACE, window, atoms._NET_WM_STATE, AtomEnum::ATOM, &states)?.check()?);
    }
    let message = ClientMessageEvent::new(32, window, atoms._NET_WM_STATE, [u32::from(on_top), atoms._NET_WM_STATE_ABOVE, 0, FROM_THE_APP, 0]);
    connection.send_event(false, root, EventMask::SUBSTRUCTURE_REDIRECT | EventMask::SUBSTRUCTURE_NOTIFY, message)?.check()?;
    Ok(connection.flush()?)
}

fn states(connection: &RustConnection, atoms: &Atoms, window: Window) -> Result<Vec<u32>, ReplyOrIdError> {
    let property = connection.get_property(false, window, atoms._NET_WM_STATE, AtomEnum::ATOM, 0, 64)?.reply()?;
    Ok(property.value32().map(Iterator::collect).unwrap_or_default())
}
