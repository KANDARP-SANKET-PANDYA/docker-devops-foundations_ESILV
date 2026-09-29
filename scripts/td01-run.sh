#!/usr/bin/env bash
set -euo pipefail

. scripts/course-env.sh

docker run -d \
  --name td01-web \
  -p 127.0.0.1:8080:8080 \
  --platform "$COURSE_IMAGE_PLATFORM" \
  "$NGINX_IMAGE"
