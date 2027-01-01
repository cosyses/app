use loco_rs::prelude::*;
use sea_orm::{QueryOrder, QuerySelect};

pub use super::_entities::notes::{ActiveModel, Column, Entity, Model};

impl ActiveModelBehavior for ActiveModel {}

impl Model {
    /// The latest 20 notes
    ///
    /// # Errors
    /// If the database does not answer the query
    pub async fn latest(db: &DatabaseConnection) -> ModelResult<Vec<Self>> {
        let notes = Entity::find().order_by_desc(Column::Id).limit(20);
        Ok(notes.all(db).await?)
    }

    /// # Errors
    /// If the database does not save the note
    pub async fn add(db: &DatabaseConnection, text: &str) -> ModelResult<Self> {
        let note = ActiveModel {
            text: ActiveValue::set(text.to_string()),
            ..Default::default()
        };
        Ok(note.insert(db).await?)
    }
}
