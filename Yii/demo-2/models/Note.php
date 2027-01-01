<?php

declare(strict_types=1);

namespace app\models;

use yii\db\ActiveRecord;

/**
 * @property int $id
 * @property string $text
 * @property string $created
 */
final class Note extends ActiveRecord
{
    public static function tableName(): string
    {
        return 'note';
    }

    public function rules(): array
    {
        return [
            ['text', 'trim'],
            ['text', 'required'],
            ['text', 'string', 'max' => 200],
        ];
    }

    public function beforeSave($insert): bool
    {
        if ($insert) {
            $this->created = gmdate('Y-m-d H:i:s');
        }

        return parent::beforeSave($insert);
    }

    /**
     * @return array<Note> the latest 20 notes
     */
    public static function latest(): array
    {
        return self::find()->orderBy(['id' => SORT_DESC])->limit(20)->all();
    }
}
