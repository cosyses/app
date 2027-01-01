<?php

declare(strict_types=1);

use yii\db\Migration;

final class m260101_000000_create_note_table extends Migration
{
    public function safeUp(): void
    {
        $this->createTable('note', [
            'id' => $this->primaryKey(),
            'text' => $this->string(200)->notNull(),
            'created' => $this->dateTime()->notNull(),
        ]);
    }

    public function safeDown(): void
    {
        $this->dropTable('note');
    }
}
