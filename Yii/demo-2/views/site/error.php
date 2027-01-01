<?php

declare(strict_types=1);

/** @var yii\web\View $this */
/** @var string $name */
/** @var string $message */

use yii\helpers\Html;

$this->title = $name;
?>
  <h1><?= Html::encode($name) ?></h1>
  <p><?= Html::encode($message) ?></p>
  <p><a href="/">Back to the notes</a></p>
