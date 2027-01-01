<?php

declare(strict_types=1);

namespace App;

use Composer\InstalledVersions;
use Psr\Http\Message\ResponseInterface as Response;
use Psr\Http\Message\ServerRequestInterface as Request;
use Slim\App;
use Slim\Factory\AppFactory;
use Slim\Views\Twig;

final class Application
{
    public static function create(?Notes $notes = null): App
    {
        $app = AppFactory::create();
        $twig = Twig::create(__DIR__ . '/../templates');
        $notes ??= Notes::open((string) getenv('DATABASE_URL'), __DIR__ . '/../var');

        $app->addBodyParsingMiddleware();
        $app->addRoutingMiddleware();
        $app->addErrorMiddleware(getenv('APP_ENV') === 'development', true, true);

        $app->get('/', fn (Request $request, Response $response) => $twig->render($response, 'index.html.twig', [
            'version' => InstalledVersions::getPrettyVersion('slim/slim'),
            'php' => PHP_VERSION,
            'database' => $notes->database,
            'notes' => $notes->latest(),
        ]));

        $app->post('/notes', function (Request $request, Response $response) use ($notes): Response {
            if (!self::isSameOrigin($request)) {
                return $response->withStatus(403);
            }
            $body = $request->getParsedBody();
            $text = is_array($body) ? ($body['text'] ?? null) : null;
            if (!is_string($text) || !$notes->add($text)) {
                $response->getBody()->write('A note has 1 to 200 characters');

                return $response->withStatus(422)->withHeader('Content-Type', 'text/plain; charset=utf-8');
            }

            return $response->withStatus(303)->withHeader('Location', '/');
        });

        $app->get('/api/notes', function (Request $request, Response $response) use ($notes): Response {
            $response->getBody()->write(json_encode($notes->latest(), JSON_THROW_ON_ERROR));

            return $response->withHeader('Content-Type', 'application/json');
        });

        return $app;
    }

    /** Whether a form was sent by a page of this site, browsers send the origin with every form */
    private static function isSameOrigin(Request $request): bool
    {
        $origin = $request->getHeaderLine('Origin');

        return $origin === '' || preg_replace('~^https?://~', '', $origin) === $request->getHeaderLine('Host');
    }
}
