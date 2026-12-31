<?php
declare(strict_types=1);

namespace App\Model\Table;

use Cake\ORM\Query\SelectQuery;
use Cake\ORM\Table;
use Cake\Validation\Validator;

/**
 * The notes of the start page
 */
class NotesTable extends Table
{
    /**
     * Fills the field created of new notes
     *
     * @param array<string, mixed> $config The configuration of the table
     * @return void
     */
    public function initialize(array $config): void
    {
        parent::initialize($config);

        $this->addBehavior('Timestamp');
    }

    /**
     * A note has 1 to 200 characters
     *
     * @param \Cake\Validation\Validator $validator The validator to extend
     * @return \Cake\Validation\Validator
     */
    public function validationDefault(Validator $validator): Validator
    {
        return $validator
            ->scalar('text')
            ->requirePresence('text', 'create')
            ->notEmptyString('text')
            ->maxLength('text', 200);
    }

    /**
     * Finds the newest notes
     *
     * @param \Cake\ORM\Query\SelectQuery $query The query to extend
     * @return \Cake\ORM\Query\SelectQuery
     */
    public function findLatest(SelectQuery $query): SelectQuery
    {
        return $query->orderByDesc('id')->limit(20);
    }
}
