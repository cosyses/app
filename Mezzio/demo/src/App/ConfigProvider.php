<?php

declare(strict_types=1);

namespace App;

use Laminas\ServiceManager\AbstractFactory\ReflectionBasedAbstractFactory;
use Laminas\Stratigility\Middleware\ErrorHandler;

/** The services of the application, config/config.php adds them to the configuration */
class ConfigProvider
{
    /** @return array<string, mixed> */
    public function __invoke(): array
    {
        return [
            'dependencies' => [
                'factories'  => [
                    // Creates the handlers with the services their constructors ask for
                    Handler\AddNoteHandler::class   => ReflectionBasedAbstractFactory::class,
                    Handler\HomePageHandler::class  => ReflectionBasedAbstractFactory::class,
                    Handler\ListNotesHandler::class => ReflectionBasedAbstractFactory::class,
                    Notes::class                    => NotesFactory::class,
                ],
                'invokables' => [
                    Middleware\SameOriginMiddleware::class => Middleware\SameOriginMiddleware::class,
                ],
                'delegators' => [
                    ErrorHandler::class => [LogErrors::class],
                ],
            ],
            'templates'    => [
                'paths' => [
                    'app' => ['templates/app'],
                ],
            ],
        ];
    }
}
