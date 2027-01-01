<?php

declare(strict_types=1);

use Hyperf\Contract\ApplicationInterface;
use Hyperf\Di\ClassLoader;
use Hyperf\Engine\DefaultOption;

ini_set('display_errors', 'on');
ini_set('display_startup_errors', 'on');

error_reporting(E_ALL);
date_default_timezone_set('UTC');

! defined('BASE_PATH') && define('BASE_PATH', dirname(__DIR__, 1));

require BASE_PATH . '/vendor/autoload.php';

! defined('SWOOLE_HOOK_FLAGS') && define('SWOOLE_HOOK_FLAGS', DefaultOption::hookFlags());

// A database of their own for the tests. Has to be set before Hyperf reads .env, whose values do not replace these
$testDatabase = BASE_PATH . '/runtime/test.db';
is_dir(dirname($testDatabase)) || mkdir(dirname($testDatabase));
file_put_contents($testDatabase, '');
putenv('DB_DRIVER=sqlite');
putenv('DB_DATABASE=' . $testDatabase);

ClassLoader::init();

$container = require BASE_PATH . '/config/container.php';

$container->get(ApplicationInterface::class);
