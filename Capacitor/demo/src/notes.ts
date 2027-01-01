import { Preferences } from '@capacitor/preferences'

export interface Note {
  text: string
  created: string
}

const key = 'notes'

/** The notes in the storage of the device, in a browser its local storage */
export async function loadNotes(): Promise<Note[]> {
  const { value } = await Preferences.get({ key })
  return value === null ? [] : (JSON.parse(value) as Note[])
}

/** Returns the notes with the new one, or the same notes if the text is empty */
export async function addNote(text: string): Promise<Note[]> {
  const notes = await loadNotes()
  if (text.trim() === '') {
    return notes
  }
  const note = { text: text.trim(), created: new Date().toISOString() }
  const changed = [note, ...notes].slice(0, 20)
  await Preferences.set({ key, value: JSON.stringify(changed) })
  return changed
}
