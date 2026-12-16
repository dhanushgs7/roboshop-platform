FROM python:3.12-alpine3.23
ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1
WORKDIR /app
COPY requirements.txt .
RUN apk upgrade --no-cache && pip install --no-cache-dir -r requirements.txt \
    && addgroup -g 10001 dispatch && adduser -D -H -u 10001 -G dispatch dispatch
COPY --chown=10001:10001 worker.py .
USER 10001:10001
ENTRYPOINT ["python", "worker.py"]
