<?php

declare(strict_types=1);

namespace App\Handler;

use App\Notes;
use Laminas\Diactoros\Response\JsonResponse;
use Psr\Http\Message\ResponseInterface;
use Psr\Http\Message\ServerRequestInterface;
use Psr\Http\Server\RequestHandlerInterface;

class ListNotesHandler implements RequestHandlerInterface
{
    public function __construct(private Notes $notes)
    {
    }

    public function handle(ServerRequestInterface $request): ResponseInterface
    {
        return new JsonResponse($this->notes->latest());
    }
}
