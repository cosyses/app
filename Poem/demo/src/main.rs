mod notes;
mod page;

use std::{env, error::Error, sync::Arc};

use poem::{
    Endpoint, EndpointExt, IntoResponse, Response, Route, Server, get, handler,
    http::{HeaderMap, StatusCode, header},
    listener::TcpListener,
    post,
    web::{Data, Form, Html, Redirect},
};

use notes::Notes;
use page::NewNote;

/// Logs an error and answers without its text
fn internal_error(error: impl std::fmt::Display) -> Response {
    eprintln!("{error}");
    StatusCode::INTERNAL_SERVER_ERROR.into_response()
}

#[handler]
async fn index(notes: Data<&Arc<Notes>>) -> Response {
    match page::render("Poem", "poem", &notes).await {
        Ok(page) => Html(page).into_response(),
        Err(error) => internal_error(error),
    }
}

#[handler]
async fn add(notes: Data<&Arc<Notes>>, headers: &HeaderMap, Form(note): Form<NewNote>) -> Response {
    let value = |name| headers.get(name).and_then(|value| value.to_str().ok());
    if !page::is_same_origin(value(header::ORIGIN), value(header::HOST)) {
        return StatusCode::FORBIDDEN.into_response();
    }
    let Some(text) = page::note_text(&note.text) else {
        return (StatusCode::UNPROCESSABLE_ENTITY, page::INVALID_NOTE).into_response();
    };
    match notes.add(text).await {
        Ok(()) => Redirect::see_other("/").into_response(),
        Err(error) => internal_error(error),
    }
}

fn app(notes: Notes) -> impl Endpoint {
    Route::new().at("/", get(index)).at("/notes", post(add)).data(Arc::new(notes))
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn Error>> {
    let port: u16 = env::var("PORT").unwrap_or("8080".into()).parse()?;
    let notes = Notes::open(env::var("DATABASE_URL").ok()).await?;
    Server::new(TcpListener::bind(("0.0.0.0", port))).run(app(notes)).await?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use poem::test::TestClient;

    use super::*;

    async fn post<E: Endpoint>(client: &TestClient<E>, text: &str, origin: &str) -> StatusCode {
        let request = client.post("/notes").header("host", "example.com").header("origin", origin);
        request.form(&[("text", text)]).send().await.0.status()
    }

    #[tokio::test]
    async fn adds_a_note() {
        let client = TestClient::new(app(Notes::in_memory()));
        assert_eq!(post(&client, "First <note>", "http://example.com").await, StatusCode::SEE_OTHER);
        let page = client.get("/").send().await.0.into_body().into_string().await.unwrap();
        assert!(page.contains("First &lt;note&gt;"));
    }

    #[tokio::test]
    async fn refuses_an_empty_note() {
        let client = TestClient::new(app(Notes::in_memory()));
        assert_eq!(post(&client, " ", "http://example.com").await, StatusCode::UNPROCESSABLE_ENTITY);
    }

    #[tokio::test]
    async fn refuses_other_sites() {
        let client = TestClient::new(app(Notes::in_memory()));
        assert_eq!(post(&client, "Note", "http://evil.example").await, StatusCode::FORBIDDEN);
    }
}
