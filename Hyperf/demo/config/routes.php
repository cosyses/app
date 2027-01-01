<?php

declare(strict_types=1);

use App\Controller\NoteController;
use App\Middleware\SameOriginMiddleware;
use Hyperf\HttpServer\Router\Router;

Router::get('/', [NoteController::class, 'index']);
Router::post('/notes', [NoteController::class, 'store'], ['middleware' => [SameOriginMiddleware::class]]);
Router::get('/api/notes', [NoteController::class, 'list']);
