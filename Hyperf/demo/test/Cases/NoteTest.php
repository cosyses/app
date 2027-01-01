<?php

declare(strict_types=1);

namespace HyperfTest\Cases;

use Hyperf\Database\Schema\Schema;
use Hyperf\Testing\Http\TestResponse;
use Hyperf\Testing\TestCase;

/**
 * @internal
 * @coversNothing
 */
class NoteTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();
        $migration = require BASE_PATH . '/migrations/2027_01_01_000000_create_note_table.php';
        if (Schema::hasTable('note')) {
            $migration->down();
        }
        $migration->up();
    }

    public function testAddsANote(): void
    {
        $this->add('First <note>')->assertStatus(303);

        $this->get('/')->assertOk()->assertSee('First <note>');
    }

    public function testRefusesAnEmptyNote(): void
    {
        $this->add(' ')->assertStatus(422);
    }

    public function testRefusesOtherSites(): void
    {
        $this->add('Note', 'http://evil.example')->assertStatus(403);
    }

    private function add(string $text, string $origin = 'http://localhost'): TestResponse
    {
        return $this->post('/notes', ['text' => $text], ['Host' => 'localhost', 'Origin' => $origin]);
    }
}
