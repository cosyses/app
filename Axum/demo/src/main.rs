mod notes;
mod page;

use std::{env, error::Error, sync::Arc};

use axum::{
    Form, Router,
    extract::State,
    http::{HeaderMap, StatusCode, header},
    response::{Html, IntoResponse, Redirect, Response},
    routing::{get, post},
};
use tokio::net::TcpListener;

use notes::Notes;
use page::NewNote;

/// Logs an error and answers without its text
fn internal_error(error: impl std::fmt::Display) -> Response {
    eprintln!("{error}");
    StatusCode::INTERNAL_SERVER_ERROR.into_response()
}

async fn index(State(notes): State<Arc<Notes>>) -> Response {
    match page::render("Axum", "axum", &notes).await {
        Ok(page) => Html(page).into_response(),
        Err(error) => internal_error(error),
    }
}

async fn add(State(notes): State<Arc<Notes>>, headers: HeaderMap, Form(note): Form<NewNote>) -> Response {
    let value = |name| headers.get(name).and_then(|value| value.to_str().ok());
    if !page::is_same_origin(value(header::ORIGIN), value(header::HOST)) {
        return StatusCode::FORBIDDEN.into_response();
    }
    let Some(text) = page::note_text(&note.text) else {
        return (StatusCode::UNPROCESSABLE_ENTITY, page::INVALID_NOTE).into_response();
    };
    match notes.add(text).await {
        Ok(()) => Redirect::to("/").into_response(),
        Err(error) => internal_error(error),
    }
}

fn app(notes: Notes) -> Router {
    Router::new().route("/", get(index)).route("/notes", post(add)).with_state(Arc::new(notes))
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn Error>> {
    let port: u16 = env::var("PORT").unwrap_or("8080".into()).parse()?;
    let notes = Notes::open(env::var("DATABASE_URL").ok()).await?;
    axum::serve(TcpListener::bind(("0.0.0.0", port)).await?, app(notes)).await?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use axum::{
        body::{Body, to_bytes},
        http::Request,
    };
    use tower::ServiceExt;

    use super::*;

    async fn post(app: &Router, body: &'static str, origin: &str) -> StatusCode {
        let request = Request::post("/notes")
            .header(header::HOST, "example.com")
            .header(header::ORIGIN, origin)
            .header(header::CONTENT_TYPE, "application/x-www-form-urlencoded")
            .body(Body::from(body))
            .unwrap();
        app.clone().oneshot(request).await.unwrap().status()
    }

    #[tokio::test]
    async fn adds_a_note() {
        let app = app(Notes::in_memory());
        assert_eq!(post(&app, "text=First+%3Cnote%3E", "http://example.com").await, StatusCode::SEE_OTHER);
        let response = app.oneshot(Request::get("/").body(Body::empty()).unwrap()).await.unwrap();
        let page = to_bytes(response.into_body(), usize::MAX).await.unwrap();
        assert!(String::from_utf8_lossy(&page).contains("First &lt;note&gt;"));
    }

    #[tokio::test]
    async fn refuses_an_empty_note() {
        let app = app(Notes::in_memory());
        assert_eq!(post(&app, "text=+", "http://example.com").await, StatusCode::UNPROCESSABLE_ENTITY);
    }

    #[tokio::test]
    async fn refuses_other_sites() {
        let app = app(Notes::in_memory());
        assert_eq!(post(&app, "text=Note", "http://evil.example").await, StatusCode::FORBIDDEN);
    }
}
