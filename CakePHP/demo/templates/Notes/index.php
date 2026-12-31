<?php
/**
 * @var \App\View\AppView $this
 * @var string $version
 * @var string $database
 * @var \Cake\Datasource\ResultSetInterface<int, \Cake\ORM\Entity> $notes
 */
$this->disableAutoLayout();
?>
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>CakePHP demo</title>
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
  <h1>CakePHP demo</h1>
  <dl>
    <dt>CakePHP</dt><dd><?= h($version) ?></dd>
    <dt>PHP</dt><dd><?= h(PHP_VERSION) ?></dd>
    <dt>Database</dt><dd><?= h($database) ?></dd>
  </dl>
  <h2>Notes</h2>
  <?= $this->Form->create(null, ['url' => '/notes']) ?>

    <label for="text">Note</label>
    <input id="text" name="text" type="text" maxlength="200" required>
    <button>Add</button>
  <?= $this->Form->end() ?>

  <ul>
    <?php foreach ($notes as $note) : ?>
      <li><?= h($note->text) ?> <time datetime="<?= $note->created->format('Y-m-d\TH:i:s\Z') ?>"><?= $note->created->format('Y-m-d H:i') ?></time></li>
    <?php endforeach; ?>
    <?php if ($notes->isEmpty()) : ?>
      <li>No notes yet.</li>
    <?php endif; ?>
  </ul>
</body>
</html>
