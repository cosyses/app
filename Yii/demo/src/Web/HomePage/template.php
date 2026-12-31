<?php

declare(strict_types=1);

use Yiisoft\Html\Html;
use Yiisoft\Yii\View\Renderer\Csrf;

/**
 * @var Csrf $csrf
 * @var string $version
 * @var string $database
 * @var list<array{id: int|string, text: string, created: string}> $notes
 */
?>
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Yii demo</title>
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
  <h1>Yii demo</h1>
  <dl>
    <dt>Yii</dt><dd>3 (yiisoft/yii-http <?= Html::encode($version) ?>)</dd>
    <dt>PHP</dt><dd><?= Html::encode(PHP_VERSION) ?></dd>
    <dt>Database</dt><dd><?= Html::encode($database) ?></dd>
  </dl>
  <h2>Notes</h2>
  <form action="/notes" method="post">
    <?= $csrf->hiddenInput() ?>

    <label for="text">Note</label>
    <input id="text" name="text" type="text" maxlength="200" required>
    <button>Add</button>
  </form>
  <ul>
    <?php foreach ($notes as $note): ?>
      <li><?= Html::encode($note['text']) ?> <time datetime="<?= Html::encodeAttribute(str_replace(' ', 'T', $note['created'])) ?>Z"><?= Html::encode(substr($note['created'], 0, 16)) ?></time></li>
    <?php endforeach ?>
    <?php if ($notes === []): ?>
      <li>No notes yet.</li>
    <?php endif ?>
  </ul>
</body>
</html>
