interface Page {
  framework: string;
  version: string;
  database: string;
  notes: { text: string; created: string }[];
}

const entities: Record<string, string> = { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' };

function escape(text: string): string {
  return text.replace(/[&<>"']/g, (character) => entities[character] ?? character);
}

// Bun also has a version of Node.js, the one it is compatible with
const bun = process.versions['bun'];
const [runtime, runtimeVersion] = bun ? ['Bun', bun] : ['Node.js', process.versions.node];

/** The start page of the demo, an application with more pages uses a template engine */
export function renderPage({ framework, version, database, notes }: Page): string {
  const items = notes.map((note) => `<li>${escape(note.text)} <time datetime="${note.created}">${note.created.slice(0, 16).replace('T', ' ')}</time></li>`);

  return `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${framework} demo</title>
  <style>
    :root { color-scheme: light dark; }
    body { font: 1rem/1.5 system-ui, sans-serif; max-width: 40rem; margin: 3rem auto; padding: 0 1rem; }
    dl { display: grid; grid-template-columns: max-content 1fr; gap: .25rem 1.5rem; }
    dt { font-weight: 600; }
    dd { margin: 0; }
    form { display: flex; flex-wrap: wrap; gap: .5rem; align-items: center; }
    input { flex: 1; min-width: 12rem; }
    input, button { font: inherit; padding: .4rem .6rem; }
    time { opacity: .7; font-size: .875rem; }
  </style>
</head>
<body>
  <h1>${framework} demo</h1>
  <dl>
    <dt>${framework}</dt><dd>${version}</dd>
    <dt>${runtime}</dt><dd>${runtimeVersion}</dd>
    <dt>Database</dt><dd>${database}</dd>
  </dl>
  <h2>Notes</h2>
  <form action="/notes" method="post">
    <label for="text">Note</label>
    <input id="text" name="text" type="text" maxlength="200" required>
    <button>Add</button>
  </form>
  <ul>${items.join('') || '<li>No notes yet.</li>'}</ul>
</body>
</html>
`;
}
