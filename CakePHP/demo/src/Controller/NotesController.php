<?php
declare(strict_types=1);

namespace App\Controller;

use Cake\Core\Configure;
use Cake\Database\Driver\Postgres;
use Cake\Database\Driver\Sqlite;
use Cake\Http\Response;

/**
 * Shows and adds notes
 *
 * @property \App\Model\Table\NotesTable $Notes
 */
class NotesController extends AppController
{
    /**
     * The start page
     *
     * @return void
     */
    public function index(): void
    {
        $driver = $this->Notes->getConnection()->getDriver();
        $this->set([
            'version' => Configure::version(),
            'database' => match (true) {
                $driver instanceof Postgres => 'PostgreSQL',
                $driver instanceof Sqlite => 'SQLite',
                default => $driver::class,
            },
            'notes' => $this->Notes->find('latest')->all(),
        ]);
    }

    /**
     * Adds the note of the form
     *
     * @return \Cake\Http\Response
     */
    public function add(): Response
    {
        $text = $this->request->getData('text');
        $note = $this->Notes->newEntity(['text' => is_string($text) ? trim($text) : '']);
        if (!$this->Notes->save($note)) {
            return $this->response
                ->withStatus(422)
                ->withType('text/plain')
                ->withStringBody('A note has 1 to 200 characters');
        }

        // Without a host, so it also works behind a proxy with another address than the base URL
        return $this->response->withStatus(303)->withHeader('Location', '/');
    }

    /**
     * The notes as JSON
     *
     * @return \Cake\Http\Response
     */
    public function api(): Response
    {
        return $this->response
            ->withType('application/json')
            ->withStringBody(json_encode($this->Notes->find('latest')->all(), JSON_THROW_ON_ERROR));
    }
}
