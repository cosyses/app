<?php

declare(strict_types=1);

namespace App\Web\HomePage;

use App\Note\NoteRepository;
use Composer\InstalledVersions;
use Psr\Http\Message\ResponseInterface;
use Yiisoft\Yii\View\Renderer\WebViewRenderer;

final readonly class Action
{
    public function __construct(
        private WebViewRenderer $viewRenderer,
        private NoteRepository $notes,
    ) {}

    public function __invoke(): ResponseInterface
    {
        return $this->viewRenderer->renderPartial(__DIR__ . '/template', [
            'version' => InstalledVersions::getPrettyVersion('yiisoft/yii-http'),
            'database' => $this->notes->databaseName(),
            'notes' => $this->notes->latest(),
        ]);
    }
}
