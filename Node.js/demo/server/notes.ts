import pg from 'pg';

export interface Note {
  id: number;
  text: string;
  created: string;
}

interface Store {
  latest(): Promise<Note[]>;
  add(text: string): Promise<void>;
}

async function openPostgresql(connectionString: string): Promise<Store> {
  const pool = new pg.Pool({ connectionString });
  // Without a listener, a lost idle connection would end the process
  pool.on('error', (error) => console.error('Database connection lost:', error.message));
  await pool.query(
    'CREATE TABLE IF NOT EXISTS note (id serial PRIMARY KEY, text varchar(200) NOT NULL, created timestamptz NOT NULL DEFAULT now())',
  );
  return {
    async latest() {
      const result = await pool.query('SELECT id, text, created FROM note ORDER BY id DESC LIMIT 20');
      return result.rows.map((row) => ({ id: row.id, text: row.text, created: row.created.toISOString() }));
    },
    async add(text) {
      await pool.query('INSERT INTO note (text) VALUES ($1)', [text]);
    },
  };
}

async function openSqlite(path: string): Promise<Store> {
  // Not imported, because some bundlers remove the prefix node:, without which this module does not exist
  const { DatabaseSync } = process.getBuiltinModule('node:sqlite');
  const database = new DatabaseSync(path);
  database.exec(
    'CREATE TABLE IF NOT EXISTS note (id INTEGER PRIMARY KEY, text TEXT NOT NULL, created TEXT NOT NULL)',
  );
  return {
    async latest() {
      const rows = database.prepare('SELECT id, text, created FROM note ORDER BY id DESC LIMIT 20').all();
      return rows.map((row) => ({ id: Number(row['id']), text: String(row['text']), created: String(row['created']) }));
    },
    async add(text) {
      database.prepare('INSERT INTO note (text, created) VALUES (?, ?)').run(text, new Date().toISOString());
    },
  };
}

let store: Promise<Store> | undefined;

// Opened with the first request, a build may load this file too
function openStore(): Promise<Store> {
  const url = process.env['DATABASE_URL'];
  store ??= (url ? openPostgresql(url) : openSqlite(process.env['SQLITE_PATH'] || 'app.db')).catch((error) => {
    store = undefined;
    throw error;
  });
  return store;
}

export function databaseName(): string {
  return process.env['DATABASE_URL'] ? 'PostgreSQL' : 'SQLite';
}

export async function latestNotes(): Promise<Note[]> {
  return (await openStore()).latest();
}

/** Returns false if the text is empty or too long */
export async function addNote(value: unknown): Promise<boolean> {
  const text = typeof value === 'string' ? value.trim() : '';
  if (text === '' || text.length > 200) {
    return false;
  }
  await (await openStore()).add(text);
  return true;
}
