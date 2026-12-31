import { createSignal, For } from 'solid-js'
import { version } from 'solid-js/package.json'
import { addNote, loadNotes } from './notes'

function App() {
  const [notes, setNotes] = createSignal(loadNotes())

  function add(event: SubmitEvent) {
    event.preventDefault()
    const form = event.target as HTMLFormElement
    const text = String(new FormData(form).get('text'))
    setNotes((current) => addNote(current, text))
    form.reset()
  }

  return (
    <>
      <h1>SolidJS demo</h1>
      <dl>
        <dt>SolidJS</dt>
        <dd>{version}</dd>
        <dt>Mode</dt>
        <dd>{import.meta.env.MODE}</dd>
      </dl>
      <h2>Notes</h2>
      <form onSubmit={add}>
        <label for="text">Note</label>
        <input id="text" name="text" type="text" maxlength="200" required />
        <button>Add</button>
      </form>
      <ul>
        <For each={notes()} fallback={<li>No notes yet.</li>}>
          {(note) => (
            <li>
              {note.text} <time datetime={note.created}>{new Date(note.created).toLocaleString()}</time>
            </li>
          )}
        </For>
      </ul>
    </>
  )
}

export default App
