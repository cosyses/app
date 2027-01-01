use std::env;

use dioxus::{
    fullstack::{HeaderMap, StatusCode},
    prelude::*,
    server::axum::{
        Form, Router,
        response::{IntoResponse, Redirect, Response},
        routing::post,
    },
};
use serde::Deserialize;
use tokio::sync::OnceCell;

use crate::{App, NoteView, PageData, notes::Notes};

static NOTES: OnceCell<Notes> = OnceCell::const_new();

async fn notes() -> Result<&'static Notes, ServerFnError> {
    NOTES.get_or_try_init(|| Notes::open(env::var("DATABASE_URL").ok())).await.map_err(internal_error)
}

/// The version of Dioxus this program was built with
fn dioxus_version() -> &'static str {
    include_str!("../Cargo.lock")
        .split("[[package]]")
        .find(|package| package.contains("name = \"dioxus\"\n"))
        .and_then(|package| package.split("version = \"").nth(1))
        .and_then(|rest| rest.split('"').next())
        .unwrap_or("unknown")
}

fn refuse(status: StatusCode, message: &str) -> ServerFnError {
    ServerFnError::ServerError { message: message.into(), code: status.as_u16(), details: None }
}

/// Logs an error and answers without its text
fn internal_error(error: impl std::fmt::Display) -> ServerFnError {
    eprintln!("{error}");
    refuse(StatusCode::INTERNAL_SERVER_ERROR, "Internal error")
}

/// Whether a request was sent by a page of this site. Browsers tell it with HTTPS and on localhost, and send the origin
/// with every form
fn is_same_origin(headers: &HeaderMap) -> bool {
    let value = |name: &str| headers.get(name).and_then(|value| value.to_str().ok());
    if let Some(site) = value("sec-fetch-site") {
        return site == "same-origin";
    }
    // The development server replaces the host, so there is nothing to compare the origin with
    if cfg!(debug_assertions) && headers.contains_key("x-proxied-by-dioxus") {
        return true;
    }
    match value("origin") {
        None => true,
        Some(origin) => origin.split_once("://").map(|(_, host)| host) == value("host"),
    }
}

pub async fn page() -> Result<PageData, ServerFnError> {
    let notes = notes().await?;
    Ok(PageData {
        version: dioxus_version().into(),
        database: notes.database_name().into(),
        notes: notes
            .latest()
            .await
            .map_err(internal_error)?
            .into_iter()
            .map(|note| NoteView {
                text: note.text,
                created: note.created.format("%-d %b %Y, %H:%M").to_string(),
                datetime: note.created.to_rfc3339(),
            })
            .collect(),
    })
}

pub async fn add(headers: &HeaderMap, text: &str) -> Result<(), ServerFnError> {
    if !is_same_origin(headers) {
        return Err(refuse(StatusCode::FORBIDDEN, "Sent by another site."));
    }
    let text = text.trim();
    if text.is_empty() || text.chars().count() > 200 {
        return Err(refuse(StatusCode::UNPROCESSABLE_ENTITY, "A note has 1 to 200 characters."));
    }
    notes().await?.add(text.to_owned()).await.map_err(internal_error)
}

#[derive(Deserialize)]
struct NewNote {
    text: String,
}

/// The form of browsers without scripts
async fn add_from_form(headers: HeaderMap, Form(note): Form<NewNote>) -> Response {
    match add(&headers, &note.text).await {
        Ok(()) => Redirect::to("/").into_response(),
        Err(ServerFnError::ServerError { message, code, .. }) => {
            (StatusCode::from_u16(code).unwrap_or(StatusCode::INTERNAL_SERVER_ERROR), message).into_response()
        }
        Err(_) => StatusCode::INTERNAL_SERVER_ERROR.into_response(),
    }
}

fn form_router() -> Router {
    Router::new().route("/notes", post(add_from_form))
}

pub async fn router() -> Result<Router, ServerFnError> {
    // Ends the program if the database does not answer
    notes().await?;
    Ok(dioxus::server::router(App).merge(form_router()))
}

#[cfg(test)]
mod tests {
    use dioxus::server::axum::{body::Body, http::Request};
    use tower::ServiceExt;

    use super::*;

    async fn post(body: &'static str, origin: &str) -> StatusCode {
        let request = Request::post("/notes")
            .header("host", "example.com")
            .header("origin", origin)
            .header("content-type", "application/x-www-form-urlencoded")
            .body(Body::from(body))
            .unwrap();
        form_router().oneshot(request).await.unwrap().status()
    }

    #[tokio::test]
    async fn adds_a_note() {
        assert_eq!(post("text=First+note", "http://example.com").await, StatusCode::SEE_OTHER);
        assert!(page().await.unwrap().notes.iter().any(|note| note.text == "First note"));
    }

    #[tokio::test]
    async fn refuses_an_empty_note() {
        assert_eq!(post("text=+", "http://example.com").await, StatusCode::UNPROCESSABLE_ENTITY);
    }

    #[tokio::test]
    async fn refuses_other_sites() {
        assert_eq!(post("text=Note", "http://evil.example").await, StatusCode::FORBIDDEN);
    }

    #[test]
    fn believes_the_browser_first() {
        let mut headers = HeaderMap::new();
        headers.insert("x-proxied-by-dioxus", "true".parse().unwrap());
        headers.insert("sec-fetch-site", "cross-site".parse().unwrap());
        assert!(!is_same_origin(&headers));
        headers.insert("sec-fetch-site", "same-origin".parse().unwrap());
        assert!(is_same_origin(&headers));
    }
}
