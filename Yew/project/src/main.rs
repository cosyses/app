use yew::prelude::*;

#[component]
fn App() -> Html {
    html! { <h1>{ "Yew" }</h1> }
}

fn main() {
    yew::Renderer::<App>::new().render();
}
