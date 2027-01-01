<?php

declare(strict_types=1);

// Only for the acceptance tests, which are started with the variable YII_ENV=test. The template allows this page for
// all requests of the computer itself, those are also the requests a web server in front of the application passes on
if (getenv('YII_ENV') !== 'test') {
    http_response_code(403);
    exit('You are not allowed to access this file.');
}

define('YII_DEBUG', true);
define('YII_ENV', 'test');

require __DIR__ . '/../vendor/autoload.php';
require __DIR__ . '/../vendor/yiisoft/yii2/Yii.php';

$c3 = dirname(__DIR__) . '/c3.php';

if (file_exists($c3)) {
    require_once $c3;
}

$config = require __DIR__ . '/../config/test.php';

(new yii\web\Application($config))->run();
