<?php

declare(strict_types=1);

namespace App\Model;

use Carbon\Carbon;

/**
 * @property int $id
 * @property string $text
 * @property Carbon $created_at
 */
class Note extends Model
{
    public const UPDATED_AT = null;

    protected ?string $table = 'note';

    protected array $fillable = ['text'];

    protected array $casts = ['id' => 'integer', 'created_at' => 'datetime'];
}
