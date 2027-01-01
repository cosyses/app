<?php

return [
    'id' => 'demo-tests',
    'name' => 'Yii demo',
    'basePath' => dirname(__DIR__),
    'components' => [
        'request' => [
            'cookieValidationKey' => 'test',
            'parsers' => ['application/json' => \yii\web\JsonParser::class],
        ],
        'errorHandler' => [
            'errorAction' => 'site/error',
        ],
        'db' => require __DIR__ . '/test_db.php',
        'urlManager' => require __DIR__ . '/urls.php',
    ],
];
