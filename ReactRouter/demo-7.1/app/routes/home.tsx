import { data, Form, redirect } from "react-router";
import { version } from "react-router/package.json";

import type { Route } from "./+types/home";
import { addNote, databaseName, latestNotes } from "../.server/notes";

export function meta() {
  return [{ title: "React Router demo" }];
}

export async function loader() {
  return {
    version,
    node: process.versions.node,
    database: databaseName(),
    notes: await latestNotes(),
  };
}

export async function action({ request }: Route.ActionArgs) {
  // This version of React Router does not refuse forms that were sent by another site itself
  const origin = request.headers.get("Origin");
  if (origin && URL.parse(origin)?.host !== request.headers.get("Host")) {
    throw data("Forbidden", { status: 403 });
  }
  const form = await request.formData();
  if (!(await addNote(form.get("text")))) {
    return data({ error: "A note has 1 to 200 characters" }, { status: 422 });
  }
  return redirect("/", 303);
}

export default function Home({ loaderData, actionData }: Route.ComponentProps) {
  const { version, node, database, notes } = loaderData;
  return (
    <>
      <h1>React Router demo</h1>
      <dl>
        <dt>React Router</dt>
        <dd>{version}</dd>
        <dt>Node.js</dt>
        <dd>{node}</dd>
        <dt>Database</dt>
        <dd>{database}</dd>
      </dl>
      <h2>Notes</h2>
      {/* Another key gives an empty form after a note was added */}
      <Form method="post" key={notes[0]?.id}>
        <label htmlFor="text">Note</label>
        <input id="text" name="text" type="text" maxLength={200} required />
        <button>Add</button>
      </Form>
      {actionData?.error && <p role="alert">{actionData.error}</p>}
      <ul>
        {notes.map((note) => (
          <li key={note.id}>
            {note.text}{" "}
            <time dateTime={note.created}>
              {note.created.slice(0, 16).replace("T", " ")}
            </time>
          </li>
        ))}
        {notes.length === 0 && <li>No notes yet.</li>}
      </ul>
    </>
  );
}
