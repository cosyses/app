<?php

declare(strict_types=1);

namespace App;

use function getenv;

class NotesFactory
{
    public function __invoke(): Notes
    {
        return Notes::open((string) getenv('DATABASE_URL'), 'data');
    }
}
