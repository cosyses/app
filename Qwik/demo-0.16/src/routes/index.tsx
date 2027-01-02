import { component$, Resource, version } from "@builder.io/qwik";
import {
  useEndpoint,
  type DocumentHead,
  type RequestHandler,
} from "@builder.io/qwik-city";
import { addNote, databaseName, latestNotes, type Note } from "../server/notes";

interface Page {
  version: string;
  node: string;
  database: string;
  notes: Note[];
}

export const onGet: RequestHandler<Page> = async () => ({
  // The published package adds the commit it was built from
  version: version.split("-")[0],
  node: process.versions.node,
  database: databaseName(),
  notes: await latestNotes(),
});

export const onPost: RequestHandler<Page> = async ({ request, response, url }) => {
  const origin = request.headers.get("origin");
  if (origin && new URL(origin).host !== url.host) {
    throw response.error(403);
  }
  const form = new URLSearchParams(await request.text());
  if (!(await addNote(form.get("text")))) {
    throw response.error(422);
  }
  throw response.redirect("/", 303);
};

export default component$(() => {
  const endpoint = useEndpoint<Page>();
  return (
    <Resource
      value={endpoint}
      onResolved={(page) => (
        <>
          <h1>Qwik demo</h1>
          <dl>
            <dt>Qwik</dt>
            <dd>{page.version}</dd>
            <dt>Node.js</dt>
            <dd>{page.node}</dd>
            <dt>Database</dt>
            <dd>{page.database}</dd>
          </dl>
          <h2>Notes</h2>
          <form action="/" method="post">
            <label for="text">Note</label>
            <input id="text" name="text" type="text" maxLength={200} required />
            <button>Add</button>
          </form>
          <ul>
            {page.notes.map((note) => (
              <li key={note.id}>
                {note.text}{" "}
                <time dateTime={note.created}>
                  {note.created.slice(0, 16).replace("T", " ")}
                </time>
              </li>
            ))}
            {page.notes.length === 0 && <li>No notes yet.</li>}
          </ul>
        </>
      )}
    />
  );
});

export const head: DocumentHead = { title: "Qwik demo" };
