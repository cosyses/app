<?php

declare(strict_types=1);

namespace App;

use Laminas\Stratigility\Middleware\ErrorHandler;
use Psr\Container\ContainerInterface;
use Throwable;

use function error_log;

/** Writes errors to the log, Mezzio itself only shows an error page */
class LogErrors
{
    /** @param callable(): ErrorHandler $create */
    public function __invoke(ContainerInterface $container, string $name, callable $create): ErrorHandler
    {
        $errorHandler = $create();
        $errorHandler->attachListener(static function (Throwable $error): void {
            error_log((string) $error);
        });

        return $errorHandler;
    }
}
