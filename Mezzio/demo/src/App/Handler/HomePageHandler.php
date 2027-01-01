<?php

declare(strict_types=1);

namespace App\Handler;

use App\Notes;
use Composer\InstalledVersions;
use Laminas\Diactoros\Response\HtmlResponse;
use Mezzio\Template\TemplateRendererInterface;
use Psr\Http\Message\ResponseInterface;
use Psr\Http\Message\ServerRequestInterface;
use Psr\Http\Server\RequestHandlerInterface;

use const PHP_VERSION;

class HomePageHandler implements RequestHandlerInterface
{
    public function __construct(private TemplateRendererInterface $template, private Notes $notes)
    {
    }

    public function handle(ServerRequestInterface $request): ResponseInterface
    {
        return new HtmlResponse($this->template->render('app::home-page', [
            'version'  => InstalledVersions::getPrettyVersion('mezzio/mezzio'),
            'php'      => PHP_VERSION,
            'database' => $this->notes->database,
            'notes'    => $this->notes->latest(),
        ]));
    }
}
