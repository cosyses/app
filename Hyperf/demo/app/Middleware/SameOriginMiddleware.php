<?php

declare(strict_types=1);

namespace App\Middleware;

use Hyperf\HttpServer\Contract\ResponseInterface as HttpResponse;
use Psr\Http\Message\ResponseInterface;
use Psr\Http\Message\ServerRequestInterface;
use Psr\Http\Server\MiddlewareInterface;
use Psr\Http\Server\RequestHandlerInterface;

/** Refuses forms of other sites, browsers send the origin of the page with every form */
class SameOriginMiddleware implements MiddlewareInterface
{
    public function __construct(private HttpResponse $response)
    {
    }

    public function process(ServerRequestInterface $request, RequestHandlerInterface $handler): ResponseInterface
    {
        $origin = $request->getHeaderLine('Origin');
        if ($origin !== '' && preg_replace('~^https?://~', '', $origin) !== $request->getHeaderLine('Host')) {
            return $this->response->raw('Forbidden')->withStatus(403);
        }

        return $handler->handle($request);
    }
}
