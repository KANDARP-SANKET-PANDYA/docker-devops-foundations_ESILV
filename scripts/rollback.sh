#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_NAME="${COMPOSE_PROJECT_NAME:-docker-delivery}"
STATE_DIR="deploy/state"
CURRENT_FILE="${STATE_DIR}/current-image"
PREVIOUS_FILE="${STATE_DIR}/previous-image"
PENDING_FILE="${STATE_DIR}/pending-image"
MARKER_FILE="${STATE_DIR}/interrupted.marker"

if [[ ! -f "$CURRENT_FILE" || ! -f "$PREVIOUS_FILE" ]]; then
  echo "ERROR: recorded current-image and previous-image state files are required" >&2
  exit 1
fi

CURRENT_IMAGE="$(cat "$CURRENT_FILE")"
TARGET_IMAGE="$(cat "$PREVIOUS_FILE")"

if [[ ! "$TARGET_IMAGE" =~ ^ghcr\.io/[a-z0-9._-]+(/[a-z0-9._-]+)+@sha256:[a-f0-9]{64}$ ]]; then
  echo "ERROR: recorded previous image is not a valid immutable GHCR digest: ${TARGET_IMAGE}" >&2
  exit 1
fi

printf '%s\n' "$TARGET_IMAGE" > "$PENDING_FILE"
printf 'rollback_started_utc=%s from=%s to=%s\n' "$(date -u +%FT%TZ)" "$CURRENT_IMAGE" "$TARGET_IMAGE" > "$MARKER_FILE"

DELIVERY_API_IMAGE="$TARGET_IMAGE" docker compose -p "$PROJECT_NAME" pull delivery-api
DELIVERY_API_IMAGE="$TARGET_IMAGE" docker compose -p "$PROJECT_NAME" up -d --no-build --wait --wait-timeout 120 delivery-api

ACTUAL_IMAGE="$(docker inspect --format '{{.Config.Image}}' "${PROJECT_NAME}-delivery-api-1")"
if [[ "$ACTUAL_IMAGE" != "$TARGET_IMAGE" ]]; then
  echo "ERROR: rolled back image ${ACTUAL_IMAGE} does not match ${TARGET_IMAGE}" >&2
  exit 1
fi

OCI_SHA="$(docker image inspect "$TARGET_IMAGE" --format '{{index .Config.Labels "org.opencontainers.image.revision"}}' 2>/dev/null || true)"
if [[ -n "$OCI_SHA" ]]; then
  EXPECTED_GIT_SHA="$OCI_SHA" bash scripts/smoke.sh
  DELIVERY_API_IMAGE="$TARGET_IMAGE" EXPECTED_GIT_SHA="$OCI_SHA" bash scripts/regression.sh
else
  bash scripts/smoke.sh
  DELIVERY_API_IMAGE="$TARGET_IMAGE" bash scripts/regression.sh
fi

printf '%s\n' "$CURRENT_IMAGE" > "$PREVIOUS_FILE"
printf '%s\n' "$TARGET_IMAGE" > "$CURRENT_FILE"
rm -f "$PENDING_FILE" "$MARKER_FILE"
echo "PASS: rolled back to ${TARGET_IMAGE}"
