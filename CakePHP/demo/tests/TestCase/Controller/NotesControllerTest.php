<?php
declare(strict_types=1);

namespace App\Test\TestCase\Controller;

use Cake\TestSuite\IntegrationTestTrait;
use Cake\TestSuite\TestCase;

/**
 * Tests the start page and its form
 */
class NotesControllerTest extends TestCase
{
    use IntegrationTestTrait;

    /**
     * @return void
     */
    public function testAddsANote(): void
    {
        $this->enableCsrfToken();
        $this->post('/notes', ['text' => 'First <note>']);
        $this->assertResponseCode(303);

        $this->get('/');
        $this->assertResponseOk();
        $this->assertResponseContains('First &lt;note&gt;');
    }

    /**
     * @return void
     */
    public function testRefusesAnEmptyNote(): void
    {
        $this->enableCsrfToken();
        $this->post('/notes', ['text' => ' ']);

        $this->assertResponseCode(422);
    }

    /**
     * @return void
     */
    public function testRefusesAFormWithoutToken(): void
    {
        $this->post('/notes', ['text' => 'Note']);

        $this->assertResponseCode(403);
    }
}
