<?php

declare(strict_types=1);

use App\Environment;
use Yiisoft\Db\Connection\ConnectionInterface;
use Yiisoft\Db\Pgsql;
use Yiisoft\Db\Sqlite;

// PostgreSQL with a database URL, otherwise SQLite. Tests get a database that only exists as long as the connection
return [
    ConnectionInterface::class => static function (): ConnectionInterface {
        if (Environment::isTest()) {
            return new Sqlite\Connection(new Sqlite\Driver('sqlite::memory:'));
        }

        $url = (string) getenv('DATABASE_URL');
        if ($url === '') {
            return new Sqlite\Connection(new Sqlite\Driver('sqlite:' . dirname(__DIR__, 3) . '/runtime/app.db'));
        }

        $parts = parse_url($url);

        return new Pgsql\Connection(
            new Pgsql\Driver(
                new Pgsql\Dsn(
                    host: $parts['host'],
                    databaseName: rawurldecode(ltrim($parts['path'], '/')),
                    port: (string) ($parts['port'] ?? 5432),
                ),
                rawurldecode($parts['user']),
                rawurldecode($parts['pass'] ?? ''),
            ),
        );
    },
];
