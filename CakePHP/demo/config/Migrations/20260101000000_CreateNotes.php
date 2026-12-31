<?php
declare(strict_types=1);

use Migrations\BaseMigration;

class CreateNotes extends BaseMigration
{
    /**
     * Creates the table, a rollback removes it
     *
     * @return void
     */
    public function change(): void
    {
        $this->table('notes')
            ->addColumn('text', 'string', ['limit' => 200, 'null' => false])
            ->addColumn('created', 'datetime', ['null' => false])
            ->create();
    }
}
