<?php

namespace App\Tests;

use Doctrine\ORM\EntityManagerInterface;
use Doctrine\ORM\Tools\SchemaTool;
use Symfony\Bundle\FrameworkBundle\KernelBrowser;
use Symfony\Bundle\FrameworkBundle\Test\WebTestCase;

class NoteTest extends WebTestCase
{
    private KernelBrowser $client;

    protected function setUp(): void
    {
        $this->client = static::createClient();
        // Keeps the connection and with it the database in memory
        $this->client->disableReboot();

        $entityManager = static::getContainer()->get(EntityManagerInterface::class);
        $entityManager->getConfiguration()->setUseSchemaEditorApi(true);
        (new SchemaTool($entityManager))->createSchema($entityManager->getMetadataFactory()->getAllMetadata());
    }

    public function testAddsANoteWithTheForm(): void
    {
        $this->client->request('GET', '/');
        $this->client->submitForm('Add', ['text' => 'First <note>']);
        self::assertResponseRedirects('/', 303);

        $this->client->request('GET', '/');
        self::assertStringContainsString('First &lt;note&gt;', (string) $this->client->getResponse()->getContent());
    }

    public function testRefusesAFormWithoutToken(): void
    {
        $this->client->request('POST', '/notes', ['text' => 'Note']);

        self::assertResponseStatusCodeSame(403);
    }

    public function testAddsANoteWithTheApi(): void
    {
        $this->post('Second');
        self::assertResponseStatusCodeSame(201);

        $this->client->request('GET', '/api/notes', server: ['HTTP_ACCEPT' => 'application/ld+json']);
        $notes = json_decode((string) $this->client->getResponse()->getContent(), true, flags: \JSON_THROW_ON_ERROR);
        self::assertSame('Second', $notes['member'][0]['text']);
    }

    public function testRefusesAnEmptyNote(): void
    {
        $this->post(' ');

        self::assertResponseStatusCodeSame(422);
    }

    private function post(string $text): void
    {
        $this->client->request(
            'POST',
            '/api/notes',
            server: ['CONTENT_TYPE' => 'application/ld+json', 'HTTP_ACCEPT' => 'application/ld+json'],
            content: json_encode(['text' => $text], \JSON_THROW_ON_ERROR),
        );
    }
}
