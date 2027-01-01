mod notes;
// Rocket reads forms with a trait of its own instead of NewNote
#[allow(dead_code)]
mod page;

use std::{env, error::Error};

use rocket::{
    Build, FromForm, Request, Rocket, State,
    form::Form,
    get,
    http::Status,
    post,
    request::{FromRequest, Outcome},
    response::{Redirect, content::RawHtml},
    routes,
};

use notes::Notes;

#[derive(FromForm)]
struct NoteForm {
    text: String,
}

/// Only lets requests pass that come from a page of this site
struct SameOrigin;

#[rocket::async_trait]
impl<'r> FromRequest<'r> for SameOrigin {
    type Error = ();

    async fn from_request(request: &'r Request<'_>) -> Outcome<Self, ()> {
        let headers = request.headers();
        if page::is_same_origin(headers.get_one("Origin"), headers.get_one("Host")) {
            Outcome::Success(Self)
        } else {
            Outcome::Error((Status::Forbidden, ()))
        }
    }
}

/// Logs an error and answers without its text
fn internal_error(error: impl std::fmt::Display) -> Status {
    eprintln!("{error}");
    Status::InternalServerError
}

#[get("/")]
async fn index(notes: &State<Notes>) -> Result<RawHtml<String>, Status> {
    page::render("Rocket", "rocket", notes).await.map(RawHtml).map_err(internal_error)
}

#[post("/notes", data = "<note>")]
async fn add(
    _origin: SameOrigin,
    notes: &State<Notes>,
    note: Form<NoteForm>,
) -> Result<Redirect, (Status, &'static str)> {
    let text = page::note_text(&note.text).ok_or((Status::UnprocessableEntity, page::INVALID_NOTE))?;
    notes.add(text).await.map_err(|error| (internal_error(error), "The note was not saved."))?;
    Ok(Redirect::to("/"))
}

fn app(notes: Notes) -> Rocket<Build> {
    rocket::build().manage(notes).mount("/", routes![index, add])
}

#[rocket::main]
async fn main() -> Result<(), Box<dyn Error>> {
    let notes = Notes::open(env::var("DATABASE_URL").ok()).await?;
    app(notes).launch().await?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use rocket::{
        http::{ContentType, Header},
        local::blocking::Client,
    };

    use super::*;

    fn post(client: &Client, body: &str, origin: &'static str) -> Status {
        let request = client.post("/notes").header(ContentType::Form).header(Header::new("Host", "example.com"));
        request.header(Header::new("Origin", origin)).body(body).dispatch().status()
    }

    #[test]
    fn adds_a_note() {
        let client = Client::tracked(app(Notes::in_memory())).unwrap();
        assert_eq!(post(&client, "text=First+%3Cnote%3E", "http://example.com"), Status::SeeOther);
        let page = client.get("/").dispatch().into_string().unwrap();
        assert!(page.contains("First &lt;note&gt;"));
    }

    #[test]
    fn refuses_an_empty_note() {
        let client = Client::tracked(app(Notes::in_memory())).unwrap();
        assert_eq!(post(&client, "text=+", "http://example.com"), Status::UnprocessableEntity);
    }

    #[test]
    fn refuses_other_sites() {
        let client = Client::tracked(app(Notes::in_memory())).unwrap();
        assert_eq!(post(&client, "text=Note", "http://evil.example"), Status::Forbidden);
    }
}
