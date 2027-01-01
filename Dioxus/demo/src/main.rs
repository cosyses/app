#[cfg(feature = "server")]
mod notes;
#[cfg(feature = "server")]
mod server;

use dioxus::prelude::*;
use serde::{Deserialize, Serialize};

#[derive(Clone, PartialEq, Serialize, Deserialize)]
struct NoteView {
    text: String,
    created: String,
    datetime: String,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
struct PageData {
    version: String,
    database: String,
    notes: Vec<NoteView>,
}

fn main() {
    #[cfg(feature = "server")]
    dioxus::serve(|| async { Ok(server::router().await?) });
    #[cfg(not(feature = "server"))]
    dioxus::launch(App);
}

#[get("/api/page")]
async fn load_page() -> Result<PageData, ServerFnError> {
    server::page().await
}

/// Adds a note and returns the latest ones
#[post("/api/notes", headers: dioxus::fullstack::HeaderMap)]
async fn add_note(text: String) -> Result<Vec<NoteView>, ServerFnError> {
    server::add(&headers, &text).await?;
    Ok(server::page().await?.notes)
}

#[component]
fn App() -> Element {
    let page = use_server_future(load_page)?;
    let mut text = use_signal(String::new);
    let mut added = use_signal(|| None::<Vec<NoteView>>);
    let mut message = use_signal(|| None::<String>);

    let submit = move |event: FormEvent| async move {
        // Without scripts the browser sends the form to /notes
        event.prevent_default();
        let value = match event.get_first("text") {
            Some(FormValue::Text(value)) => value,
            _ => String::new(),
        };
        match add_note(value).await {
            Ok(notes) => {
                added.set(Some(notes));
                message.set(None);
                text.set(String::new());
            }
            Err(error) => message.set(Some(error.to_string())),
        }
    };

    let Some(Ok(page)) = page() else {
        return rsx! {
            p { role: "alert", "The page could not be loaded." }
        };
    };
    let notes = added().unwrap_or(page.notes);

    rsx! {
        document::Title { "Dioxus demo" }
        document::Link { rel: "icon", href: "data:," }
        document::Link { rel: "stylesheet", href: asset!("/assets/main.css") }
        h1 { "Dioxus demo" }
        dl {
            dt { "Dioxus" }
            dd { "{page.version}" }
            dt { "Database" }
            dd { "{page.database}" }
        }
        h2 { "Notes" }
        form { method: "post", action: "/notes", onsubmit: submit,
            label { r#for: "text", "Note" }
            input {
                id: "text",
                name: "text",
                r#type: "text",
                maxlength: 200,
                required: true,
                value: "{text}",
                oninput: move |event| text.set(event.value()),
            }
            button { "Add" }
        }
        if let Some(message) = message() {
            p { role: "alert", "{message}" }
        }
        ul {
            if notes.is_empty() {
                li { "No notes yet." }
            }
            for note in notes {
                li {
                    "{note.text} "
                    time { datetime: "{note.datetime}", "{note.created}" }
                }
            }
        }
    }
}
