<?php

use CodeIgniter\Router\RouteCollection;

/** @var RouteCollection $routes */
$routes->get('/', 'Home::index');

$routes->group('api', ['namespace' => 'App\Controllers\Api'], static function (RouteCollection $routes): void {
    // Auth
    $routes->post('auth/register', 'AuthController::register');
    $routes->post('auth/login', 'AuthController::login');
    $routes->get('auth/me', 'AuthController::me');

    // Reports CRUD
    $routes->get('reports', 'ReportController::index');
    $routes->get('reports/(:num)', 'ReportController::show/$1');
    $routes->post('reports', 'ReportController::create');
    $routes->put('reports/(:num)', 'ReportController::update/$1');
    $routes->delete('reports/(:num)', 'ReportController::delete/$1');

    // Auto-Matching (Hasil ML Kit)
    $routes->get('reports/(:num)/matches', 'ReportController::matches/$1');
    $routes->get('matches/check', 'ReportController::checkMatches');

    // Claims
    $routes->get('reports/(:num)/claims', 'ClaimController::index/$1');
    $routes->post('reports/(:num)/claims', 'ClaimController::create/$1');
    $routes->put('claims/(:num)', 'ClaimController::update/$1');

    // CORS Preflight
    $routes->options('(:any)', static fn () => service('response')->setStatusCode(200));
});
