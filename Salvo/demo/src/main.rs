mod notes;
mod page;

use std::{env, error::Error, sync::Arc};

use salvo::{affix_state, http::header, prelude::*};

use notes::Notes;
use page::NewNote;

/// Logs an error and answers without its text
fn internal_error(response: &mut Response, error: impl std::fmt::Display) {
    eprintln!("{error}");
    response.status_code(StatusCode::INTERNAL_SERVER_ERROR);
}

fn notes(depot: &Depot) -> Arc<Notes> {
    depot.get_typed::<Arc<Notes>>().expect("the router injects the notes").clone()
}

#[handler]
async fn index(depot: &mut Depot, response: &mut Response) {
    match page::render("Salvo", "salvo", &notes(depot)).await {
        Ok(page) => response.render(Text::Html(page)),
        Err(error) => internal_error(response, error),
    }
}

#[handler]
async fn add(request: &mut Request, depot: &mut Depot, response: &mut Response) {
    let value = |name| request.headers().get(name).and_then(|value| value.to_str().ok());
    if !page::is_same_origin(value(header::ORIGIN), value(header::HOST)) {
        response.status_code(StatusCode::FORBIDDEN);
        return;
    }
    let Ok(note) = request.parse_form::<NewNote>().await else {
        response.status_code(StatusCode::BAD_REQUEST);
        return;
    };
    let Some(text) = page::note_text(&note.text) else {
        response.status_code(StatusCode::UNPROCESSABLE_ENTITY).render(page::INVALID_NOTE);
        return;
    };
    match notes(depot).add(text).await {
        Ok(()) => response.render(Redirect::other("/")),
        Err(error) => internal_error(response, error),
    }
}

fn app(notes: Notes) -> Router {
    Router::new().hoop(affix_state::inject(Arc::new(notes))).get(index).push(Router::with_path("notes").post(add))
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn Error>> {
    let port: u16 = env::var("PORT").unwrap_or("8080".into()).parse()?;
    let notes = Notes::open(env::var("DATABASE_URL").ok()).await?;
    let acceptor = TcpListener::new(("0.0.0.0", port)).try_bind().await?;
    Server::new(acceptor).try_serve(app(notes)).await?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use salvo::test::{ResponseExt, TestClient};

    use super::*;

    async fn post(app: &Service, text: &str, origin: &str) -> Option<StatusCode> {
        let request = TestClient::post("http://example.com/notes")
            .add_header("host", "example.com", true)
            .add_header("origin", origin, true);
        request.form(&[("text", text)]).send(app).await.status_code
    }

    #[tokio::test]
    async fn adds_a_note() {
        let app = Service::new(app(Notes::in_memory()));
        assert_eq!(post(&app, "First <note>", "http://example.com").await, Some(StatusCode::SEE_OTHER));
        let page = TestClient::get("http://example.com/").send(&app).await.take_string().await.unwrap();
        assert!(page.contains("First &lt;note&gt;"));
    }

    #[tokio::test]
    async fn refuses_an_empty_note() {
        let app = Service::new(app(Notes::in_memory()));
        assert_eq!(post(&app, " ", "http://example.com").await, Some(StatusCode::UNPROCESSABLE_ENTITY));
    }

    #[tokio::test]
    async fn refuses_other_sites() {
        let app = Service::new(app(Notes::in_memory()));
        assert_eq!(post(&app, "Note", "http://evil.example").await, Some(StatusCode::FORBIDDEN));
    }
}
