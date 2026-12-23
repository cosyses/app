export interface Note {
  id: string
  text: string
  created: string
}

const key = 'notes'

/** The notes of this browser, an application with a backend would fetch them */
export function loadNotes(): Note[] {
  try {
    return JSON.parse(localStorage.getItem(key) ?? '[]') as Note[]
  } catch {
    return []
  }
}

/** Returns the notes with the new one, or the same notes if the text is empty */
export function addNote(notes: Note[], text: string): Note[] {
  if (text.trim() === '') {
    return notes
  }
  const now = new Date().toISOString()
  const changed = [{ id: `${now}-${notes.length}`, text: text.trim(), created: now }, ...notes].slice(0, 20)
  localStorage.setItem(key, JSON.stringify(changed))
  return changed
}
