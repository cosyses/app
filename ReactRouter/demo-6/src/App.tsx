import { Form, redirect, useLoaderData } from 'react-router-dom'
import type { ActionFunctionArgs } from 'react-router-dom'
import { version } from 'react-router-dom/package.json'
import { addNote, loadNotes } from './notes'
import type { Note } from './notes'

export function loader() {
  return loadNotes()
}

export async function action({ request }: ActionFunctionArgs) {
  const form = await request.formData()
  addNote(loadNotes(), String(form.get('text')))
  return redirect('/')
}

function App() {
  const notes = useLoaderData() as Note[]

  return (
    <>
      <h1>React Router demo</h1>
      <dl>
        <dt>React Router</dt>
        <dd>{version}</dd>
        <dt>Mode</dt>
        <dd>{import.meta.env.MODE}</dd>
      </dl>
      <h2>Notes</h2>
      {/* Another key gives an empty form after a note was added */}
      <Form method="post" key={notes[0]?.id}>
        <label htmlFor="text">Note</label>
        <input id="text" name="text" type="text" maxLength={200} required />
        <button>Add</button>
      </Form>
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
