<?php

return [
    'enablePrettyUrl' => true,
    'enableStrictParsing' => true,
    'showScriptName' => false,
    'rules' => [
        'GET /' => 'site/index',
        'POST notes' => 'site/add',
        'GET api/notes' => 'note/index',
        'POST api/notes' => 'note/create',
    ],
];
