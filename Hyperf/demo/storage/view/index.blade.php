<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Hyperf demo</title>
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
  <h1>Hyperf demo</h1>
  <dl>
    <dt>Hyperf</dt><dd>{{ $version }}</dd>
    <dt>PHP</dt><dd>{{ PHP_VERSION }}</dd>
    <dt>Swoole</dt><dd>{{ SWOOLE_VERSION }}</dd>
    <dt>Database</dt><dd>{{ $database }}</dd>
  </dl>
  <h2>Notes</h2>
  <form action="/notes" method="post">
    <label for="text">Note</label>
    <input id="text" name="text" type="text" maxlength="200" required>
    <button>Add</button>
  </form>
  <ul>
    @forelse ($notes as $note)
      <li>{{ $note->text }} <time datetime="{{ $note->created_at->toIso8601String() }}">{{ $note->created_at->format('Y-m-d H:i') }}</time></li>
    @empty
      <li>No notes yet.</li>
    @endforelse
  </ul>
</body>
</html>
