<?php

$config = [
    'id' => 'demo',
    'name' => 'Yii demo',
    'basePath' => dirname(__DIR__),
    'bootstrap' => ['log'],
    'components' => [
        'request' => [
            // A secret key of .env
            'cookieValidationKey' => getenv('COOKIE_VALIDATION_KEY') ?: '',
            // {"text": "..."} for the API
            'parsers' => ['application/json' => \yii\web\JsonParser::class],
        ],
        'cache' => [
            'class' => \yii\caching\FileCache::class,
        ],
        'errorHandler' => [
            'errorAction' => 'site/error',
        ],
        'log' => [
            'traceLevel' => YII_DEBUG ? 3 : 0,
            'targets' => [
                [
                    'class' => \yii\log\FileTarget::class,
                    'levels' => ['error', 'warning'],
                ],
            ],
        ],
        'db' => require __DIR__ . '/db.php',
        'urlManager' => require __DIR__ . '/urls.php',
    ],
];

if (YII_ENV_DEV) {
    // Only for requests of the computer itself
    $config['bootstrap'][] = 'gii';
    $config['modules']['gii'] = [
        'class' => \yii\gii\Module::class,
    ];
}

return $config;
