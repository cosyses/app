<?php

declare(strict_types=1);

namespace app\controllers;

use app\models\Note;
use yii\filters\ContentNegotiator;
use yii\rest\Controller;
use yii\web\Response;
use yii\web\UnsupportedMediaTypeHttpException;

/**
 * The notes as JSON
 */
final class NoteController extends Controller
{
    public function behaviors(): array
    {
        $behaviors = parent::behaviors();
        $behaviors['contentNegotiator'] = [
            'class' => ContentNegotiator::class,
            'formats' => ['application/json' => Response::FORMAT_JSON],
        ];

        return $behaviors;
    }

    /**
     * @return array<Note>
     */
    public function actionIndex(): array
    {
        return Note::latest();
    }

    public function actionCreate(): Note
    {
        // A page of another site can send forms without asking, but no JSON
        if (!str_starts_with((string) $this->request->contentType, 'application/json')) {
            throw new UnsupportedMediaTypeHttpException('Send the note as application/json.');
        }
        $note = new Note();
        $note->load($this->request->post(), '');
        if ($note->save()) {
            $this->response->statusCode = 201;
        }

        // With errors Yii answers with them and the status 422
        return $note;
    }
}
