use std::sync::Mutex;

use chrono::{DateTime, Utc};
use sqlx::postgres::{PgPool, PgPoolOptions};

#[derive(Clone)]
pub struct Note {
    pub text: String,
    pub created: DateTime<Utc>,
}

/// Keeps the notes in PostgreSQL, or in memory without a database
pub enum Notes {
    Database(PgPool),
    Memory(Mutex<Vec<Note>>),
}

impl Notes {
    pub fn in_memory() -> Self {
        Self::Memory(Mutex::default())
    }

    pub async fn open(database_url: Option<String>) -> Result<Self, sqlx::Error> {
        let Some(url) = database_url.filter(|url| !url.is_empty()) else {
            return Ok(Self::in_memory());
        };
        let pool = PgPoolOptions::new().max_connections(5).connect(&url).await?;
        sqlx::query(
            "CREATE TABLE IF NOT EXISTS note (
                id bigserial PRIMARY KEY,
                text varchar(200) NOT NULL,
                created timestamptz NOT NULL DEFAULT now()
            )",
        )
        .execute(&pool)
        .await?;
        Ok(Self::Database(pool))
    }

    pub fn database_name(&self) -> &'static str {
        match self {
            Self::Database(_) => "PostgreSQL",
            Self::Memory(_) => "none (kept in memory)",
        }
    }

    /// The latest 20 notes
    pub async fn latest(&self) -> Result<Vec<Note>, sqlx::Error> {
        match self {
            Self::Database(pool) => {
                let rows: Vec<(String, DateTime<Utc>)> =
                    sqlx::query_as("SELECT text, created FROM note ORDER BY id DESC LIMIT 20").fetch_all(pool).await?;
                Ok(rows.into_iter().map(|(text, created)| Note { text, created }).collect())
            }
            Self::Memory(notes) => {
                let notes = notes.lock().unwrap_or_else(|error| error.into_inner());
                Ok(notes.iter().rev().take(20).cloned().collect())
            }
        }
    }

    pub async fn add(&self, text: String) -> Result<(), sqlx::Error> {
        match self {
            Self::Database(pool) => {
                sqlx::query("INSERT INTO note (text) VALUES ($1)").bind(text).execute(pool).await?;
            }
            Self::Memory(notes) => {
                let mut notes = notes.lock().unwrap_or_else(|error| error.into_inner());
                notes.push(Note { text, created: Utc::now() });
            }
        }
        Ok(())
    }
}
