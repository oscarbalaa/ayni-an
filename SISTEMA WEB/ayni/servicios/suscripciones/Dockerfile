# Contexto: carpeta servicios/ (docker build -f suscripciones/Dockerfile .)
FROM python:3.13-slim
ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1 PORT=8080
WORKDIR /srv
COPY suscripciones/requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt && useradd --uid 10001 ayni
COPY comun ./comun
COPY suscripciones/app ./app
USER 10001
EXPOSE 8080
HEALTHCHECK --interval=20s --timeout=20s --start-period=60s --retries=6 CMD python -c "import os,urllib.request as u; u.urlopen(f'http://127.0.0.1:{os.environ[\"PORT\"]}/salud', timeout=15)"
CMD ["sh", "-c", "exec uvicorn app.main:app --host 0.0.0.0 --port $PORT --no-access-log --proxy-headers"]
