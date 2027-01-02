<?php
declare(strict_types=1);

namespace App\Model\Table;

use Cake\ORM\Query;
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
     * @param \Cake\ORM\Query $query The query to extend
     * @return \Cake\ORM\Query
     */
    public function findLatest(Query $query): Query
    {
        return $query->orderDesc('id')->limit(20);
    }
}
