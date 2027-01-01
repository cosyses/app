import { app } from 'electron';
import fs from 'node:fs';
import path from 'node:path';
import type { Note } from './api';

/** The notes are kept in the directory the system provides for the data of the application */
const notesFile = () => path.join(app.getPath('userData'), 'notes.json');

export function loadNotes(): Note[] {
  const file = notesFile();
  if (!fs.existsSync(file)) {
    return [];
  }
  return JSON.parse(fs.readFileSync(file, 'utf8')) as Note[];
}

/** Returns the notes with the new one, or the same notes if the text is empty */
export function addNote(text: unknown): Note[] {
  const notes = loadNotes();
  if (typeof text !== 'string' || text.trim() === '') {
    return notes;
  }
  const note = { text: text.trim(), created: new Date().toISOString() };
  const changed = [note, ...notes].slice(0, 20);
  // Written to a second file first, so that a crash never leaves half a file
  const file = notesFile();
  fs.writeFileSync(`${file}.new`, JSON.stringify(changed));
  fs.renameSync(`${file}.new`, file);
  return changed;
}
