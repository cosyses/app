import { Pool } from "pg";

export type Note = { id: number; text: string; created: Date };

// Kept in globalThis, because the development server loads this module again after changes
const store = globalThis as typeof globalThis & {
  demoPool?: Promise<Pool>;
  demoNotes?: Note[];
};

export const databaseName = process.env.DATABASE_URL ? "PostgreSQL" : "none (kept in memory)";

async function connect(): Promise<Pool> {
  const pool = new Pool({ connectionString: process.env.DATABASE_URL });
  // Without a listener, a lost idle connection would end the process
  pool.on("error", (error) => console.error("Database connection lost:", error.message));
  await pool.query(
    "CREATE TABLE IF NOT EXISTS note (id serial PRIMARY KEY, text varchar(200) NOT NULL, created timestamptz NOT NULL DEFAULT now())",
  );
  return pool;
}

function getPool(): Promise<Pool> {
  store.demoPool ??= connect().catch((error) => {
    store.demoPool = undefined;
    throw error;
  });
  return store.demoPool;
}

export async function listNotes(): Promise<Note[]> {
  if (!process.env.DATABASE_URL) {
    return [...(store.demoNotes ?? [])].reverse().slice(0, 20);
  }
  const pool = await getPool();
  const result = await pool.query<Note>("SELECT id, text, created FROM note ORDER BY id DESC LIMIT 20");
  return result.rows;
}

export async function addNote(text: string): Promise<void> {
  if (!process.env.DATABASE_URL) {
    store.demoNotes ??= [];
    store.demoNotes.push({ id: store.demoNotes.length + 1, text, created: new Date() });
    return;
  }
  const pool = await getPool();
  await pool.query("INSERT INTO note (text) VALUES ($1)", [text]);
}
