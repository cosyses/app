use axum::http::StatusCode;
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

/// The middleware `forgery_protection` in config refuses forms of other sites
#[debug_handler]
async fn add(State(ctx): State<AppContext>, Form(note): Form<NewNote>) -> Result<Response> {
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
