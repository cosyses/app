use axum::{
    debug_handler,
    http::{HeaderMap, StatusCode},
};
use loco_rs::prelude::*;
use sea_orm::DbBackend;
use serde::Deserialize;

use crate::models::notes;

/// The fields of the form
#[derive(Debug, Deserialize)]
struct NewNote {
    text: String,
}

/// The version of Loco this program was built with
fn loco_version() -> &'static str {
    include_str!("../../Cargo.lock")
        .split("[[package]]")
        .find(|package| package.contains("name = \"loco-rs\"\n"))
        .and_then(|package| package.split("version = \"").nth(1))
        .and_then(|rest| rest.split('"').next())
        .unwrap_or("unknown")
}

/// Whether a request was sent by a page of this site. Browsers tell it with HTTPS and on localhost, and send the
/// origin with every form
fn is_same_origin(headers: &HeaderMap) -> bool {
    let value = |name: &str| headers.get(name).and_then(|value| value.to_str().ok());
    if let Some(site) = value("sec-fetch-site") {
        return site == "same-origin";
    }
    match value("origin") {
        None => true,
        Some(origin) => origin.split_once("://").map(|(_, host)| host) == value("host"),
    }
}

#[debug_handler]
async fn index(
    ViewEngine(v): ViewEngine<TeraView>,
    State(ctx): State<AppContext>,
) -> Result<Response> {
    let notes: Vec<_> = notes::Model::latest(&ctx.db)
        .await?
        .into_iter()
        .map(|note| {
            data!({
                "text": note.text,
                "created": note.created_at.format("%-d %b %Y, %H:%M").to_string(),
                "datetime": note.created_at.to_rfc3339(),
            })
        })
        .collect();
    let database = match ctx.db.get_database_backend() {
        DbBackend::Postgres => "PostgreSQL",
        _ => "SQLite",
    };
    format::render().view(
        &v,
        "home/index.html",
        data!({ "version": loco_version(), "database": database, "notes": notes }),
    )
}

#[debug_handler]
async fn add(
    State(ctx): State<AppContext>,
    headers: HeaderMap,
    Form(note): Form<NewNote>,
) -> Result<Response> {
    if !is_same_origin(&headers) {
        return Ok((StatusCode::FORBIDDEN, "Sent by another site.").into_response());
    }
    let text = note.text.trim();
    if text.is_empty() || text.chars().count() > 200 {
        let message = "A note has 1 to 200 characters.";
        return Ok((StatusCode::UNPROCESSABLE_ENTITY, message).into_response());
    }
    notes::Model::add(&ctx.db, text).await?;
    format::redirect("/")
}

pub fn routes() -> Routes {
    Routes::new().add("/", get(index)).add("/notes", post(add))
}
