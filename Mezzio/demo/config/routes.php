<?php

declare(strict_types=1);

use App\Handler\AddNoteHandler;
use App\Handler\HomePageHandler;
use App\Handler\ListNotesHandler;
use App\Middleware\SameOriginMiddleware;
use Mezzio\Application;
use Mezzio\MiddlewareFactory;
use Psr\Container\ContainerInterface;

return static function (Application $app, MiddlewareFactory $factory, ContainerInterface $container): void {
    $app->get('/', HomePageHandler::class, 'home');
    $app->post('/notes', [SameOriginMiddleware::class, AddNoteHandler::class], 'notes.add');
    $app->get('/api/notes', ListNotesHandler::class, 'api.notes');
};
