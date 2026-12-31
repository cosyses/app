<?php

namespace App\Database\Migrations;

use CodeIgniter\Database\Migration;

class CreateNote extends Migration
{
    public function up(): void
    {
        $this->forge->addField([
            'id'      => ['type' => 'INT', 'auto_increment' => true],
            'text'    => ['type' => 'VARCHAR', 'constraint' => 200],
            'created' => ['type' => 'DATETIME'],
        ]);
        $this->forge->addPrimaryKey('id');
        $this->forge->createTable('note');
    }

    public function down(): void
    {
        $this->forge->dropTable('note');
    }
}
