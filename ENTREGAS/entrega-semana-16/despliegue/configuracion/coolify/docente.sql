-- Usuario del docente: ve y edita los datos de AYNI, sin crear ni borrar tablas y sin ser superusuario.
--   psql -U ayni -d ayni -v clave=... -f docente.sql   (después de cargar el colegio; se puede repetir)
SELECT 'CREATE ROLE docente' WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'docente') \gexec
ALTER ROLE docente LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE CONNECTION LIMIT 10 PASSWORD :'clave';
REVOKE CONNECT ON DATABASE postgres FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO docente;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO docente;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO docente;
