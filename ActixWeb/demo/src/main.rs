mod notes;
mod page;

use std::{env, error::Error};

use actix_web::{
    App, HttpRequest, HttpResponse, HttpServer, get,
    http::header::{self, ContentType},
    post,
    web::{Data, Form, ServiceConfig},
};

use notes::Notes;
use page::NewNote;

/// Logs an error and answers without its text
fn internal_error(error: impl std::fmt::Display) -> HttpResponse {
    eprintln!("{error}");
    HttpResponse::InternalServerError().finish()
}

#[get("/")]
async fn index(notes: Data<Notes>) -> HttpResponse {
    match page::render("Actix Web", "actix-web", &notes).await {
        Ok(page) => HttpResponse::Ok().content_type(ContentType::html()).body(page),
        Err(error) => internal_error(error),
    }
}

#[post("/notes")]
async fn add(notes: Data<Notes>, request: HttpRequest, note: Form<NewNote>) -> HttpResponse {
    let value = |name| request.headers().get(name).and_then(|value| value.to_str().ok());
    if !page::is_same_origin(value(header::ORIGIN), value(header::HOST)) {
        return HttpResponse::Forbidden().finish();
    }
    let Some(text) = page::note_text(&note.text) else {
        return HttpResponse::UnprocessableEntity().body(page::INVALID_NOTE);
    };
    match notes.add(text).await {
        Ok(()) => HttpResponse::SeeOther().insert_header((header::LOCATION, "/")).finish(),
        Err(error) => internal_error(error),
    }
}

fn configure(config: &mut ServiceConfig) {
    config.service(index).service(add);
}

#[actix_web::main]
async fn main() -> Result<(), Box<dyn Error>> {
    let port: u16 = env::var("PORT").unwrap_or("8080".into()).parse()?;
    let notes = Data::new(Notes::open(env::var("DATABASE_URL").ok()).await?);
    HttpServer::new(move || App::new().app_data(notes.clone()).configure(configure))
        .bind(("0.0.0.0", port))?
        .run()
        .await?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use actix_web::{
        http::StatusCode,
        test::{TestRequest, call_and_read_body, call_service, init_service},
    };

    use super::*;

    fn post(text: &'static str, origin: &'static str) -> TestRequest {
        TestRequest::post()
            .uri("/notes")
            .insert_header((header::HOST, "example.com"))
            .insert_header((header::ORIGIN, origin))
            .set_form([("text", text)])
    }

    #[actix_web::test]
    async fn adds_a_note() {
        let notes = Data::new(Notes::in_memory());
        let app = init_service(App::new().app_data(notes).configure(configure)).await;
        let response = call_service(&app, post("First <note>", "http://example.com").to_request()).await;
        assert_eq!(response.status(), StatusCode::SEE_OTHER);
        let page = call_and_read_body(&app, TestRequest::get().uri("/").to_request()).await;
        assert!(String::from_utf8_lossy(&page).contains("First &lt;note&gt;"));
    }

    #[actix_web::test]
    async fn refuses_an_empty_note() {
        let notes = Data::new(Notes::in_memory());
        let app = init_service(App::new().app_data(notes).configure(configure)).await;
        let response = call_service(&app, post(" ", "http://example.com").to_request()).await;
        assert_eq!(response.status(), StatusCode::UNPROCESSABLE_ENTITY);
    }

    #[actix_web::test]
    async fn refuses_other_sites() {
        let notes = Data::new(Notes::in_memory());
        let app = init_service(App::new().app_data(notes).configure(configure)).await;
        let response = call_service(&app, post("Note", "http://evil.example").to_request()).await;
        assert_eq!(response.status(), StatusCode::FORBIDDEN);
    }
}
