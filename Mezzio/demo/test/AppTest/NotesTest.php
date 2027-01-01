<?php

declare(strict_types=1);

namespace AppTest;

use App\Notes;
use Laminas\Diactoros\ServerRequest;
use Laminas\Diactoros\Uri;
use Laminas\ServiceManager\ServiceManager;
use Mezzio\Application;
use Mezzio\Middleware\ErrorResponseGenerator;
use Mezzio\MiddlewareFactory;
use PHPUnit\Framework\TestCase;
use Psr\Http\Message\ResponseInterface;

/** Sends requests through the whole application, with a database that only exists during a test */
class NotesTest extends TestCase
{
    private Application $app;

    protected function setUp(): void
    {
        /** @var ServiceManager $container */
        $container = require 'config/container.php';
        $container->setService(Notes::class, Notes::inMemory());
        // The error page of the development mode would handle the errors of the tests, too
        $container->setAllowOverride(true);
        $container->setService(ErrorResponseGenerator::class, new ErrorResponseGenerator());

        $this->app = $container->get(Application::class);
        $factory   = $container->get(MiddlewareFactory::class);
        (require 'config/pipeline.php')($this->app, $factory, $container);
        (require 'config/routes.php')($this->app, $factory, $container);
    }

    public function testAddsANote(): void
    {
        self::assertSame(303, $this->post('First <note>')->getStatusCode());

        $page = $this->app->handle(new ServerRequest(uri: new Uri('http://localhost/'), method: 'GET'));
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
        $request = (new ServerRequest(uri: new Uri('http://localhost/notes'), method: 'POST'))
            ->withHeader('Origin', $origin)
            ->withParsedBody(['text' => $text]);

        return $this->app->handle($request);
    }
}
