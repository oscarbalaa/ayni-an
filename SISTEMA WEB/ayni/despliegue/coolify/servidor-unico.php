<?php
// Adminer solo puede conectarse a la base de AYNI, no a otros servidores de la red
require_once 'plugins/login-servers.php';

return new AdminerLoginServers(['AYNI' => ['server' => 'bd', 'driver' => 'pgsql']]);
