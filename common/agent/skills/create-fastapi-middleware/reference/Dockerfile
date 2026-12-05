FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

ARG USER=api
RUN groupadd -g 1000 $USER && useradd -m -u 1000 -g 1000 -s /bin/bash $USER
WORKDIR /home/$USER/app

# Dependencies first, so code changes do not invalidate this layer.
COPY requirements.txt .
RUN pip install -r requirements.txt

COPY pyproject.toml gunicorn_conf.py start-prod-server.sh ./
# >>> OPTIONAL SQL database
COPY alembic.ini ./
COPY migrations ./migrations
# <<< OPTIONAL
COPY src ./src
RUN pip install --no-deps . && chmod +x start-prod-server.sh

USER $USER
EXPOSE 8000

CMD ["./start-prod-server.sh"]
