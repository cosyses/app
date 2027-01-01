<?php

// A file of its own, never the database of the application
return [
    'class' => \yii\db\Connection::class,
    'dsn' => 'sqlite:@app/runtime/test.db',
];
