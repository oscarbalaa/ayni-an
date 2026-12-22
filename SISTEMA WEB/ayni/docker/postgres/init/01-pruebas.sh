#!/bin/bash
# Base de datos separada para las pruebas automáticas (no toca los datos del sistema)
set -e
createdb -U "$POSTGRES_USER" ayni_pruebas
