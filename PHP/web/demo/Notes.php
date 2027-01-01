<?php

declare(strict_types=1);

namespace App;

use PDO;

use function addcslashes;
use function gmdate;
use function is_dir;
use function ltrim;
use function mb_strlen;
use function mkdir;
use function parse_url;
use function rawurldecode;
use function sprintf;
use function trim;

/** The notes in PostgreSQL, or in SQLite (app.db in the directory) without a database URL */
final class Notes
{
    private function __construct(private readonly PDO $connection, public readonly string $database)
    {
    }

    public static function open(string $url, string $directory): self
    {
        if ($url !== '') {
            $parts      = parse_url($url);
            $connection = new PDO(
                sprintf(
                    "pgsql:host=%s;port=%d;dbname='%s'",
                    $parts['host'],
                    $parts['port'] ?? 5432,
                    addcslashes(rawurldecode(ltrim($parts['path'], '/')), "'\\"),
                ),
                rawurldecode($parts['user']),
                rawurldecode($parts['pass'] ?? ''),
            );
            $id         = 'serial PRIMARY KEY';
        } else {
            if (! is_dir($directory)) {
                mkdir($directory, 0770, true);
            }
            $connection = new PDO('sqlite:' . $directory . '/app.db');
            $id         = 'integer PRIMARY KEY';
        }

        return self::prepare($connection, $url !== '' ? 'PostgreSQL' : 'SQLite', $id);
    }

    /** A database that only exists as long as the object, for tests */
    public static function inMemory(): self
    {
        return self::prepare(new PDO('sqlite::memory:'), 'SQLite', 'integer PRIMARY KEY');
    }

    /** @return list<array{id: int, text: string, created: string}> */
    public function latest(): array
    {
        return $this->connection
            ->query('SELECT id, text, created FROM note ORDER BY id DESC LIMIT 20')
            ->fetchAll(PDO::FETCH_ASSOC);
    }

    /** Returns false if the text is empty or too long */
    public function add(string $text): bool
    {
        $text = trim($text);
        if ($text === '' || mb_strlen($text) > 200) {
            return false;
        }
        $this->connection
            ->prepare('INSERT INTO note (text, created) VALUES (?, ?)')
            ->execute([$text, gmdate('Y-m-d H:i:s')]);

        return true;
    }

    private static function prepare(PDO $connection, string $database, string $id): self
    {
        $connection->exec(
            "CREATE TABLE IF NOT EXISTS note (id {$id}, text varchar(200) NOT NULL, created timestamp NOT NULL)",
        );

        return new self($connection, $database);
    }
}
