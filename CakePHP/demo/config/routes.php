<?php

use Cake\Routing\Route\DashedRoute;
use Cake\Routing\RouteBuilder;

return function (RouteBuilder $routes): void {
    $routes->setRouteClass(DashedRoute::class);

    $routes->scope('/', function (RouteBuilder $builder): void {
        $builder->get('/', 'Notes::index');
        $builder->post('/notes', 'Notes::add');
        $builder->get('/api/notes', 'Notes::api');
        $builder->connect('/pages/*', 'Pages::display');
    });
};
