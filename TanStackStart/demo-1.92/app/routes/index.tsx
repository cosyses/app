import { createFileRoute } from '@tanstack/react-router'
import { createServerFn } from '@tanstack/start'
import { version } from '@tanstack/start/package.json'
import { databaseName, latestNotes } from '../server/notes'

// Runs on the server only, the browser calls it with a request
const loadPage = createServerFn({ method: 'GET' }).handler(async () => ({
  version,
  node: process.versions.node,
  database: databaseName(),
  notes: await latestNotes(),
}))

export const Route = createFileRoute('/')({
  head: () => ({ meta: [{ title: 'TanStack Start demo' }] }),
  loader: () => loadPage(),
  component: Home,
})

function Home() {
  const { version, node, database, notes } = Route.useLoaderData()
  return (
    <>
      <h1>TanStack Start demo</h1>
      <dl>
        <dt>TanStack Start</dt>
        <dd>{version}</dd>
        <dt>Node.js</dt>
        <dd>{node}</dd>
        <dt>Database</dt>
        <dd>{database}</dd>
      </dl>
      <h2>Notes</h2>
      <form action="/api/notes" method="post">
        <label htmlFor="text">Note</label>
        <input id="text" name="text" type="text" maxLength={200} required />
        <button>Add</button>
      </form>
      <ul>
        {notes.map((note) => (
          <li key={note.id}>
            {note.text} <time dateTime={note.created}>{note.created.slice(0, 16).replace('T', ' ')}</time>
          </li>
        ))}
        {notes.length === 0 && <li>No notes yet.</li>}
      </ul>
    </>
  )
}
