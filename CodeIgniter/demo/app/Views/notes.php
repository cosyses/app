<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>CodeIgniter demo</title>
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
  <h1>CodeIgniter demo</h1>
  <dl>
    <dt>CodeIgniter</dt><dd><?= esc($version) ?></dd>
    <dt>PHP</dt><dd><?= esc(PHP_VERSION) ?></dd>
    <dt>Database</dt><dd><?= esc($database) ?></dd>
  </dl>
  <h2>Notes</h2>
  <form action="/notes" method="post">
    <?= csrf_field() ?>

    <label for="text">Note</label>
    <input id="text" name="text" type="text" maxlength="200" required>
    <button>Add</button>
  </form>
  <ul>
    <?php foreach ($notes as $note): ?>
      <li><?= esc($note['text']) ?> <time datetime="<?= esc(str_replace(' ', 'T', $note['created']), 'attr') ?>Z"><?= esc(substr($note['created'], 0, 16)) ?></time></li>
    <?php endforeach ?>
    <?php if ($notes === []): ?>
      <li>No notes yet.</li>
    <?php endif ?>
  </ul>
</body>
</html>
