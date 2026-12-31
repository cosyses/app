<?php

declare(strict_types=1);

namespace App;

use Psr\Http\Message\ResponseInterface as Response;
use Psr\Http\Message\ServerRequestInterface as Request;
use Slim\App;
use Slim\Factory\AppFactory;
use Slim\Views\Twig;

final class Application
{
    public static function create(): App
    {
        $app = AppFactory::create();
        $twig = Twig::create(__DIR__ . '/../templates');

        $app->addRoutingMiddleware();
        $app->addErrorMiddleware(getenv('APP_ENV') === 'development', true, true);

        $app->get('/', fn (Request $request, Response $response) => $twig->render($response, 'index.html.twig'));

        return $app;
    }
}
