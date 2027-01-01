import Storage from 'expo-sqlite/kv-store';

export interface Note {
  text: string;
  created: string;
}

const key = 'notes';

/** The notes in the storage of the application, a SQLite database */
export async function loadNotes(): Promise<Note[]> {
  const value = await Storage.getItem(key);
  return value === null ? [] : (JSON.parse(value) as Note[]);
}

/** Returns the notes with the new one, or the same notes if the text is empty */
export async function addNote(text: string): Promise<Note[]> {
  const notes = await loadNotes();
  if (text.trim() === '') {
    return notes;
  }
  const note = { text: text.trim(), created: new Date().toISOString() };
  const changed = [note, ...notes].slice(0, 20);
  await Storage.setItem(key, JSON.stringify(changed));
  return changed;
}
