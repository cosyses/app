<?php

declare(strict_types=1);

namespace app\controllers;

use Yii;
use app\models\Note;
use yii\web\Controller;
use yii\web\ErrorAction;
use yii\web\Response;
use yii\web\UnprocessableEntityHttpException;

/**
 * The page with the notes and its form, which Yii protects with a token
 */
final class SiteController extends Controller
{
    public function actions(): array
    {
        return [
            'error' => [
                'class' => ErrorAction::class,
            ],
        ];
    }

    public function actionIndex(): string
    {
        return $this->render('index', [
            'notes' => Note::latest(),
            'database' => Yii::$app->db->driverName === 'pgsql' ? 'PostgreSQL' : 'SQLite',
        ]);
    }

    public function actionAdd(): Response
    {
        $note = new Note();
        // Without the name of a form
        $note->load($this->request->post(), '');
        if (!$note->save()) {
            throw new UnprocessableEntityHttpException('A note has 1 to 200 characters.');
        }

        return $this->redirect(['index'], 303);
    }
}
