import {useEffect, useState, type FormEvent, type ReactNode} from 'react';
import useDocusaurusContext from '@docusaurus/useDocusaurusContext';
import Layout from '@theme/Layout';
import {addNote, loadNotes, type Note} from '../notes';
import styles from './index.module.css';

export default function Home(): ReactNode {
  const {siteMetadata} = useDocusaurusContext();
  const [notes, setNotes] = useState<Note[]>([]);
  const [text, setText] = useState('');

  // The page is built without a browser, which has the notes
  useEffect(() => setNotes(loadNotes()), []);

  function add(event: FormEvent) {
    event.preventDefault();
    setNotes(addNote(notes, text));
    setText('');
  }

  return (
    <Layout title="Demo">
      <main className={styles.demo}>
        <h1>Docusaurus demo</h1>
        <dl>
          <dt>Docusaurus</dt>
          <dd>{siteMetadata.docusaurusVersion}</dd>
          <dt>Mode</dt>
          <dd>{process.env.NODE_ENV}</dd>
        </dl>
        <h2>Notes</h2>
        <form onSubmit={add}>
          <label htmlFor="text">Note</label>
          <input
            id="text"
            value={text}
            onChange={(event) => setText(event.target.value)}
            maxLength={200}
            required
          />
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
      </main>
    </Layout>
  );
}
