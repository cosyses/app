<?php

declare(strict_types=1);

use Hyperf\Database\Commands\Migrations\InstallCommand;
use Hyperf\Database\Commands\Migrations\MigrateCommand;
use Hyperf\Database\Commands\Migrations\RollbackCommand;
use Hyperf\Database\Commands\Migrations\StatusCommand;

// Only hyperf/devtool adds them, which is not installed in production
return [
    InstallCommand::class,
    MigrateCommand::class,
    RollbackCommand::class,
    StatusCommand::class,
];
