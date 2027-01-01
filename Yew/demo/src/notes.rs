use js_sys::Date;
use serde::{Deserialize, Serialize};
use wasm_bindgen::JsValue;
use web_sys::Storage;

const KEY: &str = "notes";

#[derive(Clone, PartialEq, Serialize, Deserialize)]
pub struct Note {
    pub text: String,
    /// Milliseconds since 1970
    created: f64,
}

impl Note {
    pub fn datetime(&self) -> String {
        Date::new(&self.created.into()).to_iso_string().into()
    }

    pub fn date(&self) -> String {
        let date = Date::new(&self.created.into());
        date.to_locale_string("en-GB", &JsValue::UNDEFINED).into()
    }
}

/// The storage of the browser, which is missing if the user has switched it off
fn storage() -> Option<Storage> {
    web_sys::window()?.local_storage().ok()?
}

/// The notes of earlier visits, the latest first
pub fn load() -> Vec<Note> {
    storage()
        .and_then(|storage| storage.get_item(KEY).ok()?)
        .and_then(|json| serde_json::from_str(&json).ok())
        .unwrap_or_default()
}

pub fn save(notes: &[Note]) {
    if let (Some(storage), Ok(json)) = (storage(), serde_json::to_string(notes)) {
        // Fails if the storage is full, the notes are then only kept until the page is closed
        let _ = storage.set_item(KEY, &json);
    }
}

/// The notes with a new one in front, if its text is valid
pub fn add(notes: &[Note], text: &str) -> Option<Vec<Note>> {
    let text = text.trim();
    if text.is_empty() || text.chars().count() > 200 {
        return None;
    }
    let note = Note {
        text: text.to_owned(),
        created: Date::now(),
    };
    Some(
        std::iter::once(note)
            .chain(notes.iter().cloned())
            .take(20)
            .collect(),
    )
}
