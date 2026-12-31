<?php

namespace App\Controllers;

use App\Models\NoteModel;
use CodeIgniter\CodeIgniter;
use CodeIgniter\HTTP\ResponseInterface;

class Home extends BaseController
{
    public function index(): string
    {
        $platform = db_connect()->getPlatform();

        return view('notes', [
            'version'  => CodeIgniter::CI_VERSION,
            'database' => ['Postgre' => 'PostgreSQL', 'SQLite3' => 'SQLite'][$platform] ?? $platform,
            'notes'    => model(NoteModel::class)->latest(),
        ]);
    }

    public function add(): ResponseInterface
    {
        $text = $this->request->getPost('text');
        if (! is_string($text) || ! model(NoteModel::class)->insert(['text' => trim($text)])) {
            return $this->response
                ->setStatusCode(422)
                ->setContentType('text/plain')
                ->setBody('A note has 1 to 200 characters');
        }

        // Without a host, so it also works behind a proxy with another address than the base URL
        return $this->response->setStatusCode(303)->setHeader('Location', '/');
    }

    public function list(): ResponseInterface
    {
        return $this->response->setJSON(model(NoteModel::class)->latest());
    }
}
