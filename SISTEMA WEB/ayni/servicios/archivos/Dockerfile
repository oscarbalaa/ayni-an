# Contexto: carpeta servicios/ (docker build -f archivos/Dockerfile .)
FROM python:3.13-slim
ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1 PORT=8080
# En AWS Lambda traduce cada evento a una petición HTTP; fuera de Lambda no se ejecuta
COPY --from=public.ecr.aws/awsguru/aws-lambda-adapter:0.9.1 /lambda-adapter /opt/extensions/lambda-adapter
ENV AWS_LWA_READINESS_CHECK_PATH=/metricas
WORKDIR /srv
COPY archivos/requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt && useradd --uid 10001 ayni && mkdir /datos && chown ayni /datos
COPY comun ./comun
COPY archivos/app ./app
USER 10001
EXPOSE 8080
HEALTHCHECK --interval=20s --timeout=20s --start-period=60s --retries=6 CMD python -c "import os,urllib.request as u; u.urlopen(f'http://127.0.0.1:{os.environ[\"PORT\"]}/salud', timeout=15)"
CMD ["sh", "-c", "exec uvicorn app.main:app --host 0.0.0.0 --port $PORT --no-access-log --proxy-headers"]
