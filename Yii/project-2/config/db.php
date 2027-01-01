<?php

// DATABASE_URL of .env: postgresql://user:password@host:port/name or sqlite:@app/runtime/app.db
$url = getenv('DATABASE_URL') ?: 'sqlite:@app/runtime/app.db';

if (str_starts_with($url, 'sqlite:')) {
    return [
        'class' => \yii\db\Connection::class,
        'dsn' => $url,
    ];
}

$parts = parse_url($url);

return [
    'class' => \yii\db\Connection::class,
    'dsn' => sprintf(
        "pgsql:host=%s;port=%d;dbname='%s'",
        $parts['host'],
        $parts['port'] ?? 5432,
        addcslashes(rawurldecode(ltrim($parts['path'], '/')), "'\\"),
    ),
    'username' => rawurldecode($parts['user']),
    'password' => rawurldecode($parts['pass'] ?? ''),
    'charset' => 'utf8',
    // The application reads the structure of the tables again after "php yii cache/flush-schema"
    'enableSchemaCache' => YII_ENV_PROD,
];
