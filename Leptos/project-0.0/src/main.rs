use leptos::*;

#[component]
fn App(cx: Scope) -> Element {
    view! { cx, <h1>"Leptos"</h1> }
}

fn main() {
    mount_to_body(|cx| view! { cx, <App /> })
}
