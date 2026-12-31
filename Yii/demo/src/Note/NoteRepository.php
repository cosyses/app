<?php

declare(strict_types=1);

namespace App\Note;

use Yiisoft\Db\Connection\ConnectionInterface;
use Yiisoft\Db\Query\Query;

final readonly class NoteRepository
{
    public function __construct(private ConnectionInterface $db)
    {
        $id = $this->db->getDriverName() === 'pgsql' ? 'serial PRIMARY KEY' : 'integer PRIMARY KEY';
        $this->db
            ->createCommand(
                "CREATE TABLE IF NOT EXISTS note (id {$id}, text varchar(200) NOT NULL, created timestamp NOT NULL)",
            )
            ->execute();
    }

    public function databaseName(): string
    {
        return $this->db->getDriverName() === 'pgsql' ? 'PostgreSQL' : 'SQLite';
    }

    /**
     * @return list<array{id: int|string, text: string, created: string}>
     */
    public function latest(): array
    {
        return array_values(
            (new Query($this->db))->from('note')->orderBy(['id' => SORT_DESC])->limit(20)->all(),
        );
    }

    /**
     * Returns false if the text is empty or too long
     */
    public function add(string $text): bool
    {
        $text = trim($text);
        if ($text === '' || mb_strlen($text) > 200) {
            return false;
        }
        $this->db
            ->createCommand()
            ->insert('note', ['text' => $text, 'created' => gmdate('Y-m-d H:i:s')])
            ->execute();

        return true;
    }
}
