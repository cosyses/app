import { useState } from 'preact/hooks'
import { version } from 'preact/package.json'
import { addNote, loadNotes } from './notes'

export function App() {
  const [notes, setNotes] = useState(loadNotes)

  function add(event: Event) {
    event.preventDefault()
    const form = event.target as HTMLFormElement
    setNotes(addNote(notes, String(new FormData(form).get('text'))))
    form.reset()
  }

  return (
    <>
      <h1>Preact demo</h1>
      <dl>
        <dt>Preact</dt>
        <dd>{version}</dd>
        <dt>Mode</dt>
        <dd>{import.meta.env.MODE}</dd>
      </dl>
      <h2>Notes</h2>
      <form onSubmit={add}>
        <label for="text">Note</label>
        <input id="text" name="text" type="text" maxLength={200} required />
        <button>Add</button>
      </form>
      <ul>
        {notes.map((note) => (
          <li key={note.id}>
            {note.text} <time dateTime={note.created}>{new Date(note.created).toLocaleString()}</time>
          </li>
        ))}
        {notes.length === 0 && <li>No notes yet.</li>}
      </ul>
    </>
  )
}
