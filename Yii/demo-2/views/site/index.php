<?php

declare(strict_types=1);

/** @var yii\web\View $this */
/** @var array<app\models\Note> $notes */
/** @var string $database */

use yii\helpers\Html;

$this->title = 'Yii demo';
?>
  <h1>Yii demo</h1>
  <dl>
    <dt>Yii</dt><dd><?= Html::encode(Yii::getVersion()) ?></dd>
    <dt>PHP</dt><dd><?= Html::encode(PHP_VERSION) ?></dd>
    <dt>Database</dt><dd><?= Html::encode($database) ?></dd>
  </dl>
  <h2>Notes</h2>
  <?= Html::beginForm(['add']) ?>

    <label for="text">Note</label>
    <input id="text" name="text" type="text" maxlength="200" required>
    <button>Add</button>
  <?= Html::endForm() ?>

  <ul>
    <?php foreach ($notes as $note): ?>
      <li><?= Html::encode($note->text) ?> <time datetime="<?= Html::encode(str_replace(' ', 'T', $note->created)) ?>Z"><?= Html::encode(substr($note->created, 0, 16)) ?></time></li>
    <?php endforeach ?>
    <?php if ($notes === []): ?>
      <li>No notes yet.</li>
    <?php endif ?>
  </ul>
