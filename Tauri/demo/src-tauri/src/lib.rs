mod notes;

use notes::Note;
use serde::Serialize;
use std::path::PathBuf;
use std::time::{SystemTime, UNIX_EPOCH};
use tauri::{AppHandle, Manager};

#[derive(Serialize)]
struct Versions {
    tauri: &'static str,
    webview: String,
}

/// The notes are kept in the directory the system provides for the data of the application
fn notes_file(app: &AppHandle) -> Result<PathBuf, String> {
    let directory = app.path().app_data_dir().map_err(|e| e.to_string())?;
    Ok(directory.join("notes.json"))
}

#[tauri::command]
fn versions() -> Result<Versions, String> {
    Ok(Versions {
        tauri: tauri::VERSION,
        webview: tauri::webview_version().map_err(|e| e.to_string())?,
    })
}

#[tauri::command]
fn load_notes(app: AppHandle) -> Result<Vec<Note>, String> {
    notes::load(&notes_file(&app)?).map_err(|e| e.to_string())
}

#[tauri::command]
fn add_note(app: AppHandle, text: &str) -> Result<Vec<Note>, String> {
    let now = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_err(|e| e.to_string())?;
    notes::add(&notes_file(&app)?, text, now.as_millis() as u64).map_err(|e| e.to_string())
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![versions, load_notes, add_note])
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}
