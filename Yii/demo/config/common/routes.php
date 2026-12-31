<?php

declare(strict_types=1);

use App\Web;
use Yiisoft\Router\Group;
use Yiisoft\Router\Route;

return [
    Group::create()
        ->routes(
            Route::get('/')
                ->action(Web\HomePage\Action::class)
                ->name('home'),
            Route::post('/notes')
                ->action(Web\Notes\AddAction::class)
                ->name('notes/add'),
            Route::get('/api/notes')
                ->action(Web\Notes\ListAction::class)
                ->name('notes/list'),
        ),
];
