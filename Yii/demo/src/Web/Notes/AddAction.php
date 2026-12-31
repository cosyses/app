<?php

declare(strict_types=1);

namespace App\Web\Notes;

use App\Note\NoteRepository;
use Psr\Http\Message\ResponseFactoryInterface;
use Psr\Http\Message\ResponseInterface;
use Psr\Http\Message\ServerRequestInterface;
use Yiisoft\Http\Status;

final readonly class AddAction
{
    public function __construct(
        private ResponseFactoryInterface $responseFactory,
        private NoteRepository $notes,
    ) {}

    public function __invoke(ServerRequestInterface $request): ResponseInterface
    {
        $body = $request->getParsedBody();
        $text = is_array($body) ? ($body['text'] ?? null) : null;
        if (!is_string($text) || !$this->notes->add($text)) {
            $response = $this->responseFactory
                ->createResponse(Status::UNPROCESSABLE_ENTITY)
                ->withHeader('Content-Type', 'text/plain; charset=utf-8');
            $response->getBody()->write('A note has 1 to 200 characters');

            return $response;
        }

        return $this->responseFactory->createResponse(Status::SEE_OTHER)->withHeader('Location', '/');
    }
}
