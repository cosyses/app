<?php

use CodeIgniter\Security\Exceptions\SecurityException;
use CodeIgniter\Test\CIUnitTestCase;
use CodeIgniter\Test\DatabaseTestTrait;
use CodeIgniter\Test\FeatureTestTrait;
use CodeIgniter\Test\TestResponse;

/**
 * @internal
 */
final class NotesTest extends CIUnitTestCase
{
    use DatabaseTestTrait;
    use FeatureTestTrait;

    protected $namespace = 'App';

    public function testAddsANote(): void
    {
        $this->send('First <note>')->assertStatus(303);

        $this->assertStringContainsString('First &lt;note&gt;', (string) $this->get('/')->response()->getBody());
    }

    public function testRefusesAnEmptyNote(): void
    {
        $this->send(' ')->assertStatus(422);
    }

    public function testRefusesAFormWithoutToken(): void
    {
        $this->expectException(SecurityException::class);

        $this->post('notes', ['text' => 'Note']);
    }

    private function send(string $text): TestResponse
    {
        return $this->post('notes', ['text' => $text, csrf_token() => csrf_hash()]);
    }
}
