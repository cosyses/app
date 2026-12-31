<?php

namespace App\Models;

use CodeIgniter\Model;

class NoteModel extends Model
{
    protected $table           = 'note';
    protected $returnType      = 'array';
    protected $allowedFields   = ['text'];
    protected $useTimestamps   = true;
    protected $createdField    = 'created';
    protected $updatedField    = '';
    protected $validationRules = ['text' => 'required|max_length[200]'];

    /**
     * @return list<array{id: int|string, text: string, created: string}>
     */
    public function latest(): array
    {
        return $this->orderBy('id', 'DESC')->findAll(20);
    }
}
