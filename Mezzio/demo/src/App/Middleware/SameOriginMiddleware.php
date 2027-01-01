<?php

declare(strict_types=1);

namespace App\Middleware;

use Laminas\Diactoros\Response\EmptyResponse;
use Psr\Http\Message\ResponseInterface;
use Psr\Http\Message\ServerRequestInterface;
use Psr\Http\Server\MiddlewareInterface;
use Psr\Http\Server\RequestHandlerInterface;

use function preg_replace;

/** Refuses forms of other sites, browsers send the origin of the page with every form */
class SameOriginMiddleware implements MiddlewareInterface
{
    public function process(ServerRequestInterface $request, RequestHandlerInterface $handler): ResponseInterface
    {
        $origin = $request->getHeaderLine('Origin');
        if ($origin !== '' && preg_replace('~^https?://~', '', $origin) !== $request->getHeaderLine('Host')) {
            return new EmptyResponse(403);
        }

        return $handler->handle($request);
    }
}
