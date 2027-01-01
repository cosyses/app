<?php

declare(strict_types=1);

namespace App\Controller;

use App\Model\Note;
use Composer\InstalledVersions;
use Hyperf\Database\Model\Collection;
use Hyperf\DbConnection\Db;
use Hyperf\View\RenderInterface;
use Psr\Http\Message\ResponseInterface;

class NoteController extends AbstractController
{
    public function index(RenderInterface $render): ResponseInterface
    {
        return $render->render('index', [
            'version' => InstalledVersions::getPrettyVersion('hyperf/framework'),
            'database' => Db::connection()->getDriverName() === 'pgsql' ? 'PostgreSQL' : 'SQLite',
            'notes' => $this->list(),
        ]);
    }

    public function store(): ResponseInterface
    {
        $text = $this->request->input('text');
        $text = is_string($text) ? trim($text) : '';
        if ($text === '' || mb_strlen($text) > 200) {
            return $this->response->raw('A note has 1 to 200 characters')->withStatus(422);
        }
        Note::query()->create(['text' => $text]);

        return $this->response->raw('')->withStatus(303)->withHeader('Location', '/');
    }

    /** @return Collection<int, Note> */
    public function list(): Collection
    {
        return Note::query()->orderByDesc('id')->limit(20)->get();
    }
}
