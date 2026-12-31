use std::error::Error;

use minijinja::{Environment, context};
use serde::Deserialize;

use crate::notes::Notes;

pub const INVALID_NOTE: &str = "A note has 1 to 200 characters.";

/// The fields of the form
#[derive(Deserialize)]
pub struct NewNote {
    pub text: String,
}

/// The version of a crate this program was built with
fn crate_version(name: &str) -> &'static str {
    include_str!("../Cargo.lock")
        .split("[[package]]")
        .find(|package| package.contains(&format!("name = \"{name}\"\n")))
        .and_then(|package| package.split("version = \"").nth(1))
        .and_then(|rest| rest.split('"').next())
        .unwrap_or("unknown")
}

pub async fn render(framework: &str, crate_name: &str, notes: &Notes) -> Result<String, Box<dyn Error>> {
    let list: Vec<_> = notes
        .latest()
        .await?
        .into_iter()
        .map(|note| {
            context! {
                text => note.text,
                created => note.created.format("%-d %b %Y, %H:%M").to_string(),
                datetime => note.created.to_rfc3339(),
            }
        })
        .collect();
    let mut environment = Environment::new();
    // The name ends with .html, so all values are escaped
    environment.add_template("index.html", include_str!("../templates/index.html"))?;
    let page = environment.get_template("index.html")?.render(context! {
        framework,
        version => crate_version(crate_name),
        database => notes.database_name(),
        notes => list,
    })?;
    Ok(page)
}

/// The text of a note without surrounding spaces, if it is valid
pub fn note_text(value: &str) -> Option<String> {
    let text = value.trim();
    (!text.is_empty() && text.chars().count() <= 200).then(|| text.to_owned())
}

/// Whether a form was sent by a page of this site, browsers send the origin with every form
pub fn is_same_origin(origin: Option<&str>, host: Option<&str>) -> bool {
    match origin {
        None => true,
        Some(origin) => origin.split_once("://").map(|(_, origin_host)| origin_host) == host,
    }
}
