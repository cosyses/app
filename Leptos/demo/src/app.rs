use leptos::{form::ActionForm, html::Input, prelude::*};
use leptos_meta::{MetaTags, Stylesheet, Title, provide_meta_context};
use leptos_router::{
    SsrMode,
    components::{Route, Router, Routes},
    path,
};
use serde::{Deserialize, Serialize};

#[derive(Clone, Serialize, Deserialize)]
pub struct NoteView {
    text: String,
    created: String,
    datetime: String,
}

#[derive(Clone, Serialize, Deserialize)]
pub struct PageData {
    version: String,
    database: String,
    notes: Vec<NoteView>,
}

#[cfg(feature = "ssr")]
mod server {
    use std::sync::Arc;

    use axum::http::{HeaderMap, StatusCode, header};
    use leptos::prelude::*;

    use crate::notes::Notes;

    /// The version of Leptos this program was built with
    pub fn leptos_version() -> &'static str {
        include_str!("../Cargo.lock")
            .split("[[package]]")
            .find(|package| package.contains("name = \"leptos\"\n"))
            .and_then(|package| package.split("version = \"").nth(1))
            .and_then(|rest| rest.split('"').next())
            .unwrap_or("unknown")
    }

    pub fn notes() -> Result<Arc<Notes>, ServerFnError> {
        use_context().ok_or_else(|| ServerFnError::new("No notes"))
    }

    pub fn refuse(status: StatusCode, message: &str) -> ServerFnError {
        if let Some(response) = use_context::<leptos_axum::ResponseOptions>() {
            response.set_status(status);
        }
        ServerFnError::new(message)
    }

    /// Logs an error and answers without its text
    pub fn internal_error(error: impl std::fmt::Display) -> ServerFnError {
        eprintln!("{error}");
        refuse(StatusCode::INTERNAL_SERVER_ERROR, "Internal error")
    }

    /// Whether the request was sent by a page of this site, browsers send the origin with every form
    pub async fn is_same_origin() -> Result<bool, ServerFnError> {
        let headers: HeaderMap = leptos_axum::extract().await?;
        let value = |name| headers.get(name).and_then(|value| value.to_str().ok());
        Ok(match value(header::ORIGIN) {
            None => true,
            Some(origin) => origin.split_once("://").map(|(_, host)| host) == value(header::HOST),
        })
    }
}

#[server(endpoint = "page")]
async fn load_page() -> Result<PageData, ServerFnError> {
    let notes = server::notes()?;
    let latest = notes.latest().await.map_err(server::internal_error)?;
    Ok(PageData {
        version: server::leptos_version().into(),
        database: notes.database_name().into(),
        notes: latest
            .into_iter()
            .map(|note| NoteView {
                text: note.text,
                created: note.created.format("%-d %b %Y, %H:%M").to_string(),
                datetime: note.created.to_rfc3339(),
            })
            .collect(),
    })
}

#[server(endpoint = "notes")]
async fn add_note(text: String) -> Result<(), ServerFnError> {
    use axum::http::StatusCode;

    if !server::is_same_origin().await? {
        return Err(server::refuse(StatusCode::FORBIDDEN, "Sent by another site."));
    }
    let text = text.trim();
    if text.is_empty() || text.chars().count() > 200 {
        return Err(server::refuse(StatusCode::UNPROCESSABLE_ENTITY, "A note has 1 to 200 characters."));
    }
    server::notes()?.add(text.to_owned()).await.map_err(server::internal_error)
}

/// The document around the application, only rendered on the server
pub fn shell(options: LeptosOptions) -> impl IntoView {
    view! {
        <!DOCTYPE html>
        <html lang="en">
            <head>
                <meta charset="utf-8" />
                <meta name="viewport" content="width=device-width, initial-scale=1" />
                <link rel="icon" href="data:," />
                <AutoReload options=options.clone() />
                <HydrationScripts options />
                <MetaTags />
            </head>
            <body>
                <App />
            </body>
        </html>
    }
}

#[component]
pub fn App() -> impl IntoView {
    provide_meta_context();

    view! {
        <Stylesheet id="leptos" href="/pkg/app.css" />
        <Title text="Leptos demo" />
        <Router>
            <main>
                <Routes fallback=|| "Page not found.">
                    // Sends the page with its notes, also to browsers without scripts
                    <Route path=path!("/") view=HomePage ssr=SsrMode::Async />
                </Routes>
            </main>
        </Router>
    }
}

#[component]
fn HomePage() -> impl IntoView {
    let add = ServerAction::<AddNote>::new();
    let page = Resource::new(move || add.version().get(), |_| load_page());
    let input = NodeRef::<Input>::new();
    Effect::new(move || {
        if let (Some(Ok(())), Some(input)) = (add.value().get(), input.get()) {
            input.set_value("");
        }
    });

    view! {
        <h1>"Leptos demo"</h1>
        <Transition>
            {move || Suspend::new(async move {
                page.await
                    .map(|page| {
                        view! {
                            <dl>
                                <dt>"Leptos"</dt>
                                <dd>{page.version}</dd>
                                <dt>"Database"</dt>
                                <dd>{page.database}</dd>
                            </dl>
                        }
                    })
                    .ok()
            })}
        </Transition>
        <h2>"Notes"</h2>
        <ActionForm action=add>
            <label for="text">"Note"</label>
            <input node_ref=input id="text" name="text" type="text" maxlength="200" required />
            <button>"Add"</button>
        </ActionForm>
        {move || add.value().get().and_then(Result::err).map(|error| view! { <p role="alert">{error.to_string()}</p> })}
        <Transition>
            {move || Suspend::new(async move {
                let Ok(page) = page.await else {
                    return view! { <p role="alert">"The notes could not be loaded."</p> }.into_any();
                };
                let empty = page.notes.is_empty().then(|| view! { <li>"No notes yet."</li> });
                let notes = page
                    .notes
                    .into_iter()
                    .map(|note| view! { <li>{note.text} " " <time datetime=note.datetime>{note.created}</time></li> })
                    .collect_view();
                view! { <ul>{empty} {notes}</ul> }.into_any()
            })}
        </Transition>
    }
}
