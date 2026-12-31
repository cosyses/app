<?php

use CodeIgniter\Router\RouteCollection;

/** @var RouteCollection $routes */
$routes->get('/', 'Home::index');
$routes->post('notes', 'Home::add', ['filter' => 'csrf']);
$routes->get('api/notes', 'Home::list');
