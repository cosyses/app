import type { Metadata } from "next";
import { version as nextVersion } from "next/package.json";
import { connection } from "next/server";
import { Suspense, version as reactVersion } from "react";
import { databaseName, listNotes } from "@/lib/notes";
import { createNote } from "./actions";
import styles from "./page.module.css";

export const metadata: Metadata = { title: "Next.js demo", description: "Demo application of Cosyses" };

// Rendered for each request, the rest of the page is static
async function Notes() {
  await connection();
  const notes = await listNotes();
  if (notes.length === 0) {
    return <p>No notes yet.</p>;
  }
  return (
    <ul>
      {notes.map((note) => (
        <li key={note.id}>
          {note.text} <time dateTime={note.created.toISOString()}>{note.created.toUTCString()}</time>
        </li>
      ))}
    </ul>
  );
}

export default function Home() {
  return (
    <main className={styles.page}>
      <h1>Next.js demo</h1>
      <dl>
        <dt>Next.js</dt>
        <dd>{nextVersion}</dd>
        <dt>React</dt>
        <dd>{reactVersion}</dd>
        <dt>Node.js</dt>
        <dd>{process.versions.node}</dd>
        <dt>Database</dt>
        <dd>{databaseName}</dd>
      </dl>
      <h2>Notes</h2>
      <form action={createNote}>
        <label htmlFor="text">Note</label>
        <input id="text" name="text" type="text" maxLength={200} required />
        <button>Add</button>
      </form>
      <Suspense fallback={<p>Loading notes…</p>}>
        <Notes />
      </Suspense>
    </main>
  );
}
