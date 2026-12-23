# Contexto: carpeta del proyecto. Lo que se copia lo decide entrada.Dockerfile.dockerignore
FROM caddy:2-alpine
COPY . /srv/codigo
RUN tar -czf /tmp/ayni-codigo.tar.gz -C /srv/codigo . && mv /tmp/ayni-codigo.tar.gz /srv/codigo/
COPY despliegue/coolify/Caddyfile /etc/caddy/Caddyfile
CMD ["sh", "-c", "export DOCENTE_HASH=\"$(caddy hash-password --plaintext \"$DOCENTE_CLAVE\")\"; unset DOCENTE_CLAVE; exec caddy run --config /etc/caddy/Caddyfile"]
