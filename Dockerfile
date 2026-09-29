# syntax=docker/dockerfile:1.7

# Frozen by the semester version manifest. Students may override this build
# argument only with another instructor-approved digest.
ARG PYTHON_IMAGE=python:3.12-slim@sha256:44ff437bba879d4941b710a369a8f19266aea34b29002807f0c487fabc9eec9b

FROM ${PYTHON_IMAGE} AS builder
ENV PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1 \
    PYTHONDONTWRITEBYTECODE=1
WORKDIR /build
COPY requirements.txt ./

# Install hash-locked dependencies into an artifact directory
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt


FROM ${PYTHON_IMAGE} AS runtime

ARG APP_VERSION=1.0.0
ARG GIT_SHA=unknown
ARG SOURCE_URL=unknown

LABEL org.opencontainers.image.version="${APP_VERSION}" \
      org.opencontainers.image.source="${SOURCE_URL}" \
      org.opencontainers.image.revision="${GIT_SHA}"

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1

WORKDIR /app

# Create unprivileged user UID/GID 10001
RUN groupadd -g 10001 appgroup && \
    useradd -u 10001 -g appgroup -m appuser

# Copy installed python dependencies from builder
COPY --from=builder /install /usr/local

# Copy application files
COPY app/ ./app/
COPY wsgi.py ./

# Secure file permissions for non-root user
RUN chown -R appuser:appgroup /app

USER 10001:10001

EXPOSE 8000
STOPSIGNAL SIGTERM

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD python3 -c "import urllib.request; urllib.request.urlopen(http://localhost:8000/healthz).read()" || exit 1

ENTRYPOINT ["gunicorn", "--bind", "0.0.0.0:8000", "--workers", "2", "wsgi:application"]
