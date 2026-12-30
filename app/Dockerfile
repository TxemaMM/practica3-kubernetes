# --- base: dependencias y código, común a las otras dos etapas ---
FROM python:3.12-slim AS base

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

RUN useradd --system --no-create-home --uid 10001 appuser
COPY main.py .
COPY static static
COPY templates templates
# La web no se ejecuta como root: necesita permiso de lectura sobre estos ficheros,
# tengan los permisos que tengan en el portátil donde se construye la imagen
RUN chmod -R a+rX /app

# --- test: añade pytest y los tests (docker build --target test) ---
FROM base AS test

COPY requirements-dev.txt .
RUN pip install --no-cache-dir -r requirements-dev.txt
COPY pytest.ini .
COPY tests tests
USER appuser

CMD ["python", "-m", "pytest"]

# --- prod: la imagen que se despliega. Va la última para ser la de por defecto ---
FROM base AS prod

USER appuser
EXPOSE 5000

CMD ["sh", "-c", "exec gunicorn --bind 0.0.0.0:5000 --workers ${GUNICORN_WORKERS:-2} --threads ${GUNICORN_THREADS:-4} --access-logfile - main:app"]
