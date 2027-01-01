mod notes;

use web_sys::HtmlInputElement;
use yew::prelude::*;

use notes::Note;

/// The version of Yew this program was built with
fn yew_version() -> &'static str {
    include_str!("../Cargo.lock")
        .split("[[package]]")
        .find(|package| package.contains("name = \"yew\"\n"))
        .and_then(|package| package.split("version = \"").nth(1))
        .and_then(|rest| rest.split('"').next())
        .unwrap_or("unknown")
}

#[component]
fn App() -> Html {
    let notes = use_state(notes::load);
    let input = use_node_ref();

    let onsubmit = {
        let (notes, input) = (notes.clone(), input.clone());
        Callback::from(move |event: SubmitEvent| {
            event.prevent_default();
            let Some(field) = input.cast::<HtmlInputElement>() else {
                return;
            };
            if let Some(changed) = notes::add(&notes, &field.value()) {
                notes::save(&changed);
                notes.set(changed);
                field.set_value("");
            }
        })
    };

    html! {
        <main>
            <h1>{ "Yew demo" }</h1>
            <dl>
                <dt>{ "Yew" }</dt><dd>{ yew_version() }</dd>
                <dt>{ "Database" }</dt><dd>{ "none (kept in the browser)" }</dd>
            </dl>
            <h2>{ "Notes" }</h2>
            <form {onsubmit}>
                <label for="text">{ "Note" }</label>
                <input ref={input} id="text" name="text" type="text" maxlength="200" required=true />
                <button>{ "Add" }</button>
            </form>
            <ul>
                if notes.is_empty() {
                    <li>{ "No notes yet." }</li>
                }
                { for notes.iter().map(|note: &Note| html! {
                    <li>{ &note.text }{ " " }<time datetime={note.datetime()}>{ note.date() }</time></li>
                }) }
            </ul>
        </main>
    }
}

fn main() {
    yew::Renderer::<App>::new().render();
}
