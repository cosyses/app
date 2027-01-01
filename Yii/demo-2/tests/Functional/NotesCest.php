<?php

declare(strict_types=1);

namespace app\tests\Functional;

use Yii;
use app\tests\Support\FunctionalTester;
use m260101_000000_create_note_table;

final class NotesCest
{
    public function _before(FunctionalTester $I): void
    {
        // The module Yii2 takes back all changes of a test, also this one
        if (Yii::$app->db->getTableSchema('note', true) === null) {
            require_once Yii::getAlias('@app/migrations/m260101_000000_create_note_table.php');
            (new m260101_000000_create_note_table(['db' => Yii::$app->db, 'compact' => true]))->up();
        }
        $I->amOnPage('/');
    }

    public function addsANote(FunctionalTester $I): void
    {
        $I->see('No notes yet.');
        $I->submitForm('form', ['text' => ' First <note> ']);
        $I->see('First <note>', 'li');
        $I->seeInSource('First &lt;note&gt;');
    }

    public function refusesAnEmptyNote(FunctionalTester $I): void
    {
        $I->submitForm('form', ['text' => ' ']);
        $I->seeResponseCodeIs(422);
        $I->see('A note has 1 to 200 characters.');
    }

    public function refusesAFormWithoutToken(FunctionalTester $I): void
    {
        $I->submitForm('form', ['text' => 'Note', '_csrf' => '']);
        $I->seeResponseCodeIs(400);
    }
}
