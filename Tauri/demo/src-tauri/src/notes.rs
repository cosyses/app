use serde::{Deserialize, Serialize};
use std::fs;
use std::io;
use std::path::Path;

#[derive(Clone, Debug, Deserialize, PartialEq, Serialize)]
pub struct Note {
    pub text: String,
    /// Milliseconds since 1970
    pub created: u64,
}

pub fn load(file: &Path) -> io::Result<Vec<Note>> {
    if !file.exists() {
        return Ok(Vec::new());
    }
    Ok(serde_json::from_str(&fs::read_to_string(file)?)?)
}

/// Returns the notes with the new one, or the same notes if the text is empty
pub fn add(file: &Path, text: &str, created: u64) -> io::Result<Vec<Note>> {
    let mut notes = load(file)?;
    let text = text.trim();
    if text.is_empty() {
        return Ok(notes);
    }
    notes.insert(
        0,
        Note {
            text: text.to_string(),
            created,
        },
    );
    notes.truncate(20);
    if let Some(directory) = file.parent() {
        fs::create_dir_all(directory)?;
    }
    // Written to a second file first, so that a crash never leaves half a file
    let new_file = file.with_extension("new");
    fs::write(&new_file, serde_json::to_string(&notes)?)?;
    fs::rename(&new_file, file)?;
    Ok(notes)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn keeps_the_newest_notes_and_refuses_empty_ones() {
        let directory = std::env::temp_dir().join(format!("notes-{}", std::process::id()));
        let file = directory.join("notes.json");

        assert!(load(&file).unwrap().is_empty());
        assert!(add(&file, "   ", 1).unwrap().is_empty());
        for number in 1..=21 {
            add(&file, &format!(" Note {number} "), number).unwrap();
        }

        let notes = load(&file).unwrap();
        fs::remove_dir_all(&directory).unwrap();
        assert_eq!(notes.len(), 20);
        assert_eq!(notes[0].text, "Note 21");
        assert_eq!(notes[19].text, "Note 2");
    }
}
