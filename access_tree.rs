use loom_runtime::access::{AccessHost, AccessNode};
use loom_runtime::controls::{actions::Tap, batch::{Input, TimedInput}};
use loom_runtime::host::Effect;
use loom_runtime::layout::{box_model::Size, engine::TextAnswer, page::{TextHost, TextItem}};
use loom_runtime::model::Trust;
use loom_runtime::page::{AccessAction, Page, Surface};

const PAGE: &str = "4c4f4f4d04001200026f6e06616363657074076465636c696e6504686f6c6403726f7704416e6e6106416363657074066d656469756d0a616363656e745465787406616363656e740c706f696e74696e6748616e64074465636c696e65044e6f746504486f6c640648696464656e046e6f6e65044c6173740001010200000501040200010403000104040000010405000c0300010000050600030002000005071b0003020007000a2303001900031a1a00050812000509040003180500030c1100050a130003105100040ad7a3703d0aef3fb500050b01010300020000050c23030100080001250200000900012100050d000300020000050e750302000300030000050f4500051023030300010002010003002303040700020304050607030002000005111b0003020007000a2303031900031a1a00050812000509040003180500030c1100050a130003105100040ad7a3703d0aef3fb500050b01090000010100030002080a0b00000700";

struct Lines;
impl AccessHost for Lines {}
impl TextHost for Lines {
    fn text(&mut self, item: TextItem<'_>, _: f64) -> TextAnswer {
        TextAnswer { size: Size { width: item.text.len() as f64 * 8.0, height: 16.0 }, reusable: true }
    }
    fn image(&mut self, _: &str) -> Size {
        Size { width: 16.0, height: 16.0 }
    }
}

fn surface() -> Surface {
    Surface { viewport: Size { width: 400., height: 700. }, accessibility: true, ..Surface::default() }
}

fn after<'d>(data: &'d [u8], tabs: usize) -> Page<'d> {
    let mut page = Page::open_bytes(data, Trust::App, &[], &[], surface(), &mut Lines).unwrap();
    let next = [TimedInput { time: 0., event: Input::Traverse { forward: true } }];
    for _ in 0..tabs {
        page.step_inputs(&[], &next, surface(), &mut Lines, |_, _, _| Tap::default()).unwrap();
    }
    page
}

fn pressed(data: &[u8], tabs: usize, row: usize) -> String {
    let mut page = after(data, tabs);
    let revision = page.snapshot().unwrap().revision;
    let before = page.snapshot().unwrap().session.state()[0].clone();
    if !page.accessibility_action(revision, row as u32, AccessAction::Press, Tap::default(), &mut Lines).unwrap() {
        return "nothing".into();
    }
    let session = page.snapshot().unwrap().session;
    let mut told: Vec<String> = session.effects().iter().map(|effect| match effect {
        Effect::Emit { name, .. } => session.values().string(*name).unwrap().to_owned(),
        _ => "other effect".into(),
    }).collect();
    if session.state()[0] != before {
        told.push("switch".into());
    }
    if told.is_empty() { "nothing".into() } else { told.join(", ") }
}

#[test]
fn the_tree_of_a_row_with_controls() {
    let data: Vec<u8> = (0..PAGE.len()).step_by(2).map(|at| u8::from_str_radix(&PAGE[at..at + 2], 16).unwrap()).collect();
    for tabs in 0..=7 {
        let page = after(&data, tabs);
        let nodes: Vec<AccessNode> = page.snapshot().unwrap().access.to_vec();
        for (at, node) in nodes.iter().enumerate() {
            println!("TREE tabs={tabs} {at} {:?} label={:?} value={:?} on={:?} focused={} press={}", node.role, node.label, node.value.as_deref().unwrap_or(""), node.on, node.focused, pressed(&data, tabs, at));
        }
    }
}
