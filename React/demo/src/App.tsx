import { useState, version } from 'react'
import { addNote, loadNotes } from './notes'

function App() {
  const [notes, setNotes] = useState(loadNotes)

  function add(form: FormData) {
    setNotes(addNote(notes, String(form.get('text'))))
  }

  return (
    <>
      <h1>React demo</h1>
      <dl>
        <dt>React</dt>
        <dd>{version}</dd>
        <dt>Mode</dt>
        <dd>{import.meta.env.MODE}</dd>
      </dl>
      <h2>Notes</h2>
      <form action={add}>
        <label htmlFor="text">Note</label>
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

export default App
