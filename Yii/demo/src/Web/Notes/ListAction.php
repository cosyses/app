<?php

declare(strict_types=1);

namespace App\Web\Notes;

use App\Note\NoteRepository;
use Psr\Http\Message\ResponseFactoryInterface;
use Psr\Http\Message\ResponseInterface;

final readonly class ListAction
{
    public function __construct(
        private ResponseFactoryInterface $responseFactory,
        private NoteRepository $notes,
    ) {}

    public function __invoke(): ResponseInterface
    {
        $response = $this->responseFactory->createResponse()->withHeader('Content-Type', 'application/json');
        $response->getBody()->write(json_encode($this->notes->latest(), JSON_THROW_ON_ERROR));

        return $response;
    }
}
