use dioxus::prelude::*;

fn main() {
    dioxus::launch(App);
}

#[component]
fn App() -> Element {
    rsx! {
        document::Link { rel: "icon", href: "data:," }
        document::Link { rel: "stylesheet", href: asset!("/assets/main.css") }
        h1 { "Dioxus" }
    }
}
