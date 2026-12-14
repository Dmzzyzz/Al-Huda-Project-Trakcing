<?php

require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../helpers/response.php';

require_method(array('GET', 'HEAD'));

json_response(true, 'Server dapat dijangkau.', array(
    'service' => 'jaminan_legal_api',
    'time' => date('c'),
));
