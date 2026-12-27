
#[test]
fn table() {
    let wide = |width| Surface { viewport: Size { width, height: 700. }, ..surface() };
    let still = |now| Surface { now, reduces_motion: true, ..surface() };
    for (name, hex, change, moments) in [
        ("alternative", ROW_WITH_ALTERNATIVES, None, [wide(200.), wide(200.), wide(200.)]),
        ("page", ROW_WITH_PAGES, Some(Event::Set(SlotId(0), Given::Int(1))), [still(1.), still(2.), still(3.)]),
    ] {
        let data = compiled(hex);
        let mut page = Page::open_bytes(&data, Trust::App, &[], &[], wide(400.), &mut Lines).unwrap();
        tab(&mut page);
        tab(&mut page);
        page.step(&change.into_iter().collect::<Vec<_>>(), &[], moments[0], &mut Lines).unwrap();
        page.step(&[], &[], moments[1], &mut Lines).unwrap();
        let states: Vec<_> = page.snapshot().unwrap().access.iter().map(|node| (node.label.clone(), node.focused, node.on)).collect();
        let key = TimedInput { time: 0., event: Input::Key("return") };
        page.step_inputs(&[], &[key], moments[2], &mut Lines, |_, _, _| Tap::default()).unwrap();
        let session = page.snapshot().unwrap().session;
        let sent: Vec<_> = session.effects().iter().map(|effect| match effect {
            Effect::Emit { name, .. } => session.values().string(*name).unwrap().to_owned(),
            _ => panic!(),
        }).collect();
        println!("TABLE reader {name}: label, focused, selected {states:?} | return {sent:?}");
    }
}
