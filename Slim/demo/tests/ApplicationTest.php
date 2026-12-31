<?php

declare(strict_types=1);

namespace App\Tests;

use App\Application;
use App\Notes;
use PHPUnit\Framework\TestCase;
use Psr\Http\Message\ResponseInterface;
use Slim\App;
use Slim\Psr7\Factory\ServerRequestFactory;

final class ApplicationTest extends TestCase
{
    private App $app;

    protected function setUp(): void
    {
        $this->app = Application::create(Notes::inMemory());
    }

    public function testAddsANote(): void
    {
        self::assertSame(303, $this->post('First <note>')->getStatusCode());

        $page = $this->app->handle((new ServerRequestFactory())->createServerRequest('GET', 'http://localhost/'));
        self::assertStringContainsString('First &lt;note&gt;', (string) $page->getBody());
    }

    public function testRefusesAnEmptyNote(): void
    {
        self::assertSame(422, $this->post(' ')->getStatusCode());
    }

    public function testRefusesOtherSites(): void
    {
        self::assertSame(403, $this->post('Note', 'http://evil.example')->getStatusCode());
    }

    private function post(string $text, string $origin = 'http://localhost'): ResponseInterface
    {
        $request = (new ServerRequestFactory())
            ->createServerRequest('POST', 'http://localhost/notes')
            ->withHeader('Host', 'localhost')
            ->withHeader('Origin', $origin)
            ->withParsedBody(['text' => $text]);

        return $this->app->handle($request);
    }
}
