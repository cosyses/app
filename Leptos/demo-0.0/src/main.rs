mod notes;

use leptos::{web_sys::Event, *};

/// The version of Leptos this program was built with
fn leptos_version() -> &'static str {
    include_str!("../Cargo.lock")
        .split("[[package]]")
        .find(|package| package.contains("name = \"leptos\"\n"))
        .and_then(|package| package.split("version = \"").nth(1))
        .and_then(|rest| rest.split('"').next())
        .unwrap_or("unknown")
}

#[component]
fn App(cx: Scope) -> Element {
    let (notes, set_notes) = create_signal(cx, notes::load());
    let (text, set_text) = create_signal(cx, String::new());

    let submit = move |event: Event| {
        event.prevent_default();
        if let Some(changed) = notes::add(&notes.get(), &text.get()) {
            notes::save(&changed);
            set_notes.set(changed);
            set_text.set(String::new());
        }
    };
    let list = move || {
        notes
            .get()
            .into_iter()
            .map(|note| {
                let (datetime, date) = (note.datetime(), note.date());
                view! { cx, <li>{note.text} " " <time datetime=datetime>{date}</time></li> }
            })
            .collect::<Vec<_>>()
    };
    let empty = move || {
        notes
            .get()
            .is_empty()
            .then(|| view! { cx, <li>"No notes yet."</li> })
    };

    view! { cx,
        <main>
            <h1>"Leptos demo"</h1>
            <dl>
                <dt>"Leptos"</dt><dd>{leptos_version()}</dd>
                <dt>"Database"</dt><dd>"none (kept in the browser)"</dd>
            </dl>
            <h2>"Notes"</h2>
            <form on:submit=submit>
                <label for="text">"Note"</label>
                <input
                    id="text"
                    name="text"
                    type="text"
                    maxlength="200"
                    required
                    prop:value={move || text.get()}
                    on:input=move |event| set_text.set(event_target_value(&event))
                />
                <button>"Add"</button>
            </form>
            <ul>{empty} {list}</ul>
        </main>
    }
}

fn main() {
    mount_to_body(|cx| view! { cx, <App /> })
}
