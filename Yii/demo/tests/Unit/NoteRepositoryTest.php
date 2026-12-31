<?php

declare(strict_types=1);

namespace App\Tests\Unit;

use App\Note\NoteRepository;
use Codeception\Test\Unit;
use Yiisoft\Db\Sqlite\Connection;
use Yiisoft\Db\Sqlite\Driver;

use function PHPUnit\Framework\assertFalse;
use function PHPUnit\Framework\assertSame;
use function PHPUnit\Framework\assertTrue;

final class NoteRepositoryTest extends Unit
{
    public function testAddsANote(): void
    {
        $notes = new NoteRepository(new Connection(new Driver('sqlite::memory:')));

        assertTrue($notes->add(' First '));
        assertSame('First', $notes->latest()[0]['text']);
    }

    public function testRefusesEmptyAndLongNotes(): void
    {
        $notes = new NoteRepository(new Connection(new Driver('sqlite::memory:')));

        assertFalse($notes->add(' '));
        assertFalse($notes->add(str_repeat('a', 201)));
        assertSame([], $notes->latest());
    }
}
