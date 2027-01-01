import { component$, version } from "@builder.io/qwik";
import {
  Form,
  routeAction$,
  routeLoader$,
  type DocumentHead,
} from "@builder.io/qwik-city";
import { addNote, databaseName, latestNotes } from "../server/notes";

export const usePage = routeLoader$(async () => ({
  // The published package adds the commit it was built from
  version: version.split("-")[0],
  node: process.versions.node,
  database: databaseName(),
  notes: await latestNotes(),
}));

// The production server refuses forms that were sent by another site, the development server does not check it
export const useAddNote = routeAction$(async ({ text }, { fail, redirect }) => {
  if (!(await addNote(text))) {
    return fail(422, { message: "A note has 1 to 200 characters" });
  }
  throw redirect(303, "/");
});

export default component$(() => {
  const page = usePage();
  const action = useAddNote();
  return (
    <>
      <h1>Qwik demo</h1>
      <dl>
        <dt>Qwik</dt>
        <dd>{page.value.version}</dd>
        <dt>Node.js</dt>
        <dd>{page.value.node}</dd>
        <dt>Database</dt>
        <dd>{page.value.database}</dd>
      </dl>
      <h2>Notes</h2>
      <Form action={action} spaReset>
        <label for="text">Note</label>
        <input id="text" name="text" type="text" maxLength={200} required />
        <button>Add</button>
      </Form>
      {action.value?.failed && <p role="alert">{action.value.message}</p>}
      <ul>
        {page.value.notes.map((note) => (
          <li key={note.id}>
            {note.text}{" "}
            <time dateTime={note.created}>
              {note.created.slice(0, 16).replace("T", " ")}
            </time>
          </li>
        ))}
        {page.value.notes.length === 0 && <li>No notes yet.</li>}
      </ul>
    </>
  );
});

export const head: DocumentHead = { title: "Qwik demo" };
