
#[test]
fn table() {
    let ways = ["page", "alternative", "hidden itself", "hidden parent"];
    for (way, case) in ways.into_iter().zip(cases()) {
        for key in ["space", "return", "enter"] {
            let mut page = left(&case);
            let reader = page.snapshot().unwrap().access.iter().any(|node| node.focused);
            print!("TABLE {way} | {key} | gone: ring {} reader {reader} press {:?}", rings(&page), input(&mut page, Input::Key(key), case.leaves.1));
            let mut page = left(&case);
            show(&mut page, case.returns.0, case.returns.1);
            println!(" | shown again: ring {} press {:?}", rings(&page), input(&mut page, Input::Key(key), case.returns.1));
        }
    }
}
