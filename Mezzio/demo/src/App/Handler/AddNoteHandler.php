<?php

declare(strict_types=1);

namespace App\Handler;

use App\Notes;
use Laminas\Diactoros\Response\RedirectResponse;
use Laminas\Diactoros\Response\TextResponse;
use Psr\Http\Message\ResponseInterface;
use Psr\Http\Message\ServerRequestInterface;
use Psr\Http\Server\RequestHandlerInterface;

use function is_array;
use function is_string;

class AddNoteHandler implements RequestHandlerInterface
{
    public function __construct(private Notes $notes)
    {
    }

    public function handle(ServerRequestInterface $request): ResponseInterface
    {
        $body = $request->getParsedBody();
        $text = is_array($body) ? $body['text'] ?? null : null;
        if (! is_string($text) || ! $this->notes->add($text)) {
            return new TextResponse('A note has 1 to 200 characters', 422);
        }

        return new RedirectResponse('/', 303);
    }
}
